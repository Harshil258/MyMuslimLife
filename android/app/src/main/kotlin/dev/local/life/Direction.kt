package dev.local.life

import android.app.Activity
import android.content.Context
import android.hardware.*
import android.os.SystemClock
import android.view.Surface
import io.flutter.plugin.common.EventChannel
import kotlin.math.*

/** Foreground only. Ignore orientation without an accuracy estimate and a plausible field strength. */
class Direction(private val activity: Activity): EventChannel.StreamHandler, SensorEventListener {
    private val manager=activity.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private var output:EventChannel.EventSink?=null
    private var declination=0.0
    private var magnitude=Double.NaN
    private var lastField=0L
    private var lastSample=0L
    private val matrix=FloatArray(9)
    private val angles=FloatArray(3)
    override fun onListen(arguments:Any?,events:EventChannel.EventSink){
        onCancel(null)
        val city=arguments as List<*>
        val rotation=manager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        val magnetic=manager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
        if(rotation==null||magnetic==null||
            !manager.registerListener(this,rotation,SensorManager.SENSOR_DELAY_UI)||
            !manager.registerListener(this,magnetic,SensorManager.SENSOR_DELAY_UI)){
            manager.unregisterListener(this)
            events.error("sensor","Unavailable",null)
            return
        }
        declination=GeomagneticField((city[0] as Number).toFloat(),(city[1] as Number).toFloat(),0f,System.currentTimeMillis()).declination.toDouble()
        output=events
    }
    override fun onCancel(arguments:Any?){
        manager.unregisterListener(this)
        output=null
        magnitude=Double.NaN
    }
    override fun onAccuracyChanged(sensor:Sensor?,accuracy:Int){}
    @Suppress("DEPRECATION")
    override fun onSensorChanged(event:SensorEvent){
        val now=SystemClock.elapsedRealtime()
        val v=event.values
        if(event.sensor.type==Sensor.TYPE_MAGNETIC_FIELD){
            lastField=now
            magnitude=if(event.accuracy>=SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM)
                sqrt((v[0]*v[0]+v[1]*v[1]+v[2]*v[2]).toDouble()) else Double.NaN
            return
        }
        if(now-lastSample<100)return
        lastSample=now
        SensorManager.getRotationMatrixFromVector(matrix,v)
        SensorManager.getOrientation(matrix,angles)
        val error=if(v.size>=5)Math.toDegrees(v[4].toDouble()) else -1.0
        if(event.accuracy<SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM||
            error !in 0.0..20.0||magnitude !in 22.0..67.0||now-lastField>1200||matrix[8]<0.86f){
            output?.success(null)
            return
        }
        val correction=when(activity.windowManager.defaultDisplay.rotation){
            Surface.ROTATION_90->90
            Surface.ROTATION_180->180
            Surface.ROTATION_270->270
            else->0
        }
        val heading=(Math.toDegrees(angles[0].toDouble())+declination+correction+360)%360
        if(heading.isFinite())output?.success(heading)
    }
}
