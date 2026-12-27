package dev.local.life

import android.app.*
import android.content.*
import android.os.*
import android.security.keystore.*
import android.speech.tts.TextToSpeech
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.RenderMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import java.util.*
import javax.crypto.*
import javax.crypto.spec.GCMParameterSpec

private val channels=listOf("ordinary","vibration","quiet")
private fun Context.setupChannel(mode:Int):String {
    val m=getSystemService(NotificationManager::class.java)!!
    val key=channels[mode]
    val title=listOf("Sound","Vibration","Silent")[mode]
    val channel=NotificationChannel(key,title,if(mode==2)NotificationManager.IMPORTANCE_LOW else NotificationManager.IMPORTANCE_DEFAULT)
    if(mode!=0)channel.setSound(null,null)
    channel.enableVibration(mode==1)
    m.createNotificationChannel(channel)
    return key
}
private fun Context.allowed(mode:Int):Boolean {
    val mgr=getSystemService(NotificationManager::class.java)!!
    return mgr.areNotificationsEnabled() && mgr.getNotificationChannel(setupChannel(mode)).importance!=0
}
private fun Context.alert(t:Long,mode:Int,body:String){
    val open=PendingIntent.getActivity(
        this,
        0,
        Intent(this,MainActivity::class.java).putExtra("life_route","/today"),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
    )
    val doneIntent=PendingIntent.getBroadcast(
        this,
        (t.hashCode() and 0x7fff) + 100,
        Intent(this,Wake::class.java).setAction("dev.local.life.ACTION_MARK_DONE").putExtra("time",t),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
    )
    val postponeIntent=PendingIntent.getBroadcast(
        this,
        (t.hashCode() and 0x7fff) + 200,
        Intent(this,Wake::class.java).setAction("dev.local.life.ACTION_POSTPONE_10M").putExtra("time",t).putExtra("mode",mode),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
    )
    val n=Notification.Builder(this,setupChannel(mode))
        .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
        .setContentTitle("My Muslim Life").setContentText(body)
        .setContentIntent(open).setAutoCancel(true)
        .addAction(Notification.Action.Builder(null,"Mark done",doneIntent).build())
        .addAction(Notification.Action.Builder(null,"Postpone 10m",postponeIntent).build())
        .setVisibility(Notification.VISIBILITY_SECRET).build()
    getSystemService(NotificationManager::class.java)!!.notify(t.hashCode(),n)
}
private fun Context.hasAlarmAccess():Boolean =
    Build.VERSION.SDK_INT < 31 || getSystemService(AlarmManager::class.java)!!.canScheduleExactAlarms()

private fun Context.schedule(values: List<Long>, modes:List<Int>, body:String, requested:Set<Long>): Boolean {
    val prefs = getSharedPreferences("alerts", Context.MODE_PRIVATE)
    val manager = getSystemService(AlarmManager::class.java)!!
    val old = prefs.getStringSet("times",emptySet()).orEmpty()
    val now=System.currentTimeMillis()
    val fresh=values.withIndex().filter{it.value>now}.associate{it.value to modes[it.index]}.toSortedMap()
    val editor=prefs.edit().clear().putString("body",body).putStringSet("times",fresh.keys.map{it.toString()}.toSet())
    fresh.forEach{(time,mode)->editor.putInt("mode$time",mode)}
    editor.putStringSet("precise",fresh.keys.filter{it in requested}.map{it.toString()}.toSet())
    check(editor.commit())
    fun pending(t:Long,slot:Int=0) = PendingIntent.getBroadcast(this,slot,Intent(this,Wake::class.java).setData(android.net.Uri.parse("life:local/$t")).putExtra("time",t),PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
    old.forEach { manager.cancel(pending(it.toLong()));manager.cancel(pending(it.toLong(),1)) }
    // Remove pre-upgrade alarms which used array positions as identifiers.
    (0 until old.size).forEach {
        PendingIntent.getBroadcast(this,it,Intent(this,Wake::class.java),PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_NO_CREATE)?.let(manager::cancel)
    }
    val allowedModes=fresh.values.distinct().associateWith{allowed(it)}
    var ok=true
    fresh.forEach{(time,mode)->
        if(allowedModes[mode]==true) {
            // Keep an independent fallback if Android revokes exact access mid-cycle.
            val approximate=runCatching { manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,time,pending(time)) }.isSuccess
            val precise=time in requested && hasAlarmAccess() && runCatching {
                manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,time,pending(time,1))
            }.isSuccess
            if(!approximate && !precise)ok=false
        }else ok=false
    }
    if(fresh.isEmpty())getSystemService(NotificationManager::class.java)!!.cancelAll()
    return ok
}
class Wake:BroadcastReceiver(){
    override fun onReceive(c:Context,i:Intent){
        val prefs=c.getSharedPreferences("alerts",Context.MODE_PRIVATE)
        val times=prefs.getStringSet("times",emptySet()).orEmpty().map{it.toLong()}
        val body=prefs.getString("body",null)?:"You have a reminder"
        fun mode(t:Long)=prefs.getInt("mode$t",0)
        when(i.action){
            "dev.local.life.ACTION_MARK_DONE" -> {
                val t=i.getLongExtra("time",0L)
                c.getSystemService(NotificationManager::class.java)?.cancel(t.hashCode())
                val actions=(prefs.getStringSet("pendingActions",emptySet()).orEmpty() + "mark_done:$t").toList().takeLast(12).toSet()
                prefs.edit().putStringSet("pendingActions",actions).apply()
                return
            }
            "dev.local.life.ACTION_POSTPONE_10M" -> {
                val t=i.getLongExtra("time",0L)
                val m=i.getIntExtra("mode",0)
                c.getSystemService(NotificationManager::class.java)?.cancel(t.hashCode())
                val retryAt=System.currentTimeMillis()+600000L
                val actions=(prefs.getStringSet("pendingActions",emptySet()).orEmpty() + "postpone:10:$t").toList().takeLast(12).toSet()
                prefs.edit().putStringSet("pendingActions",actions).apply()
                val newTimes=(times + retryAt).distinct()
                val newModes=newTimes.map{if(it==retryAt) m else mode(it)}
                val precise=prefs.getStringSet("precise",emptySet()).orEmpty().map{it.toLong()}.toSet()
                runCatching{c.schedule(newTimes,newModes,body,precise)}
                return
            }
            null -> {}
            else -> {
                runCatching{c.schedule(times,times.map{mode(it)},body,prefs.getStringSet("precise",emptySet()).orEmpty().map{it.toLong()}.toSet())}
                runCatching{ClockWidget.refreshAll(c)}
                return
            }
        }
        val t=i.getLongExtra("time",0)
        if(t !in times || System.currentTimeMillis()-t !in 0L..3600000L)return
        // Both pending intents are delivered on the main thread. Consume once.
        if(!prefs.edit().putStringSet("times",times.filter{it!=t}.map{it.toString()}.toSet()).commit())return
        runCatching {
            if(c.allowed(mode(t))){
                c.alert(t,mode(t),body)
                val delivered=(prefs.getStringSet("delivered",emptySet()).orEmpty() + t.toString()).sorted().takeLast(10).toSet()
                prefs.edit().putStringSet("delivered",delivered).apply()
            }
        }
    }
}
// First show a focusable native window. Waiting for engine libraries in
// FlutterActivity.onCreate can exhaust Android's input timeout on cold boots.
class MainActivity : Activity() {
    private var loading = false
    private var ready = false

    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        setContentView(android.widget.ProgressBar(this), android.widget.FrameLayout.LayoutParams(
            android.view.ViewGroup.LayoutParams.WRAP_CONTENT,
            android.view.ViewGroup.LayoutParams.WRAP_CONTENT,
            android.view.Gravity.CENTER_HORIZONTAL or android.view.Gravity.BOTTOM
        ).apply { bottomMargin = (resources.displayMetrics.density * 72).toInt() })
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (!hasFocus || isFinishing) return
        if (ready) {
            openPlanner()
        } else if (!loading) {
            loading = true
            val loader = io.flutter.FlutterInjector.instance().flutterLoader()
            loader.startInitialization(applicationContext)
            val args = io.flutter.embedding.engine.FlutterShellArgs.fromIntent(intent)
            loader.ensureInitializationCompleteAsync(applicationContext, args.toArray(), Handler(Looper.getMainLooper())) {
                ready = true
                if (!isDestroyed && !isFinishing && hasWindowFocus()) openPlanner()
            }
        }
    }

    private fun openPlanner() {
        val route = intent.getStringExtra("life_route")
        if (route != null) {
            getSharedPreferences("clock", 0).edit().putString("pendingRoute", route).apply()
        }
        startActivity(Intent(this, PlannerActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            if (route != null) putExtra("life_route", route)
        })
        finish()
    }
}

class PlannerActivity:FlutterActivity(){
    private var locationReply:MethodChannel.Result?=null
    private var stopLookup:(()->Unit)?=null
    private fun finishLocation(point:android.location.Location?=null){
        stopLookup?.invoke()
        stopLookup=null
        locationReply?.success(point?.let{listOf(it.latitude,it.longitude)})
        locationReply=null
    }
    @Suppress("DEPRECATION")
    private fun locate(){
        try{
            check(checkSelfPermission(android.Manifest.permission.ACCESS_COARSE_LOCATION)==0)
            val manager=getSystemService(android.location.LocationManager::class.java)!!
            val provider=android.location.LocationManager.NETWORK_PROVIDER
            if(!manager.isProviderEnabled(provider)){finishLocation();return}
            val handler=Handler(Looper.getMainLooper())
            val timeout=Runnable { finishLocation() }
            val listener=object: android.location.LocationListener{
                override fun onLocationChanged(value:android.location.Location){
                    val age=SystemClock.elapsedRealtimeNanos()-value.elapsedRealtimeNanos
                    finishLocation(if(age in 0..300000000000L && value.hasAccuracy() && value.accuracy<=10000f)value else null)
                }
                override fun onProviderDisabled(provider:String){finishLocation()}
                override fun onProviderEnabled(provider:String){}
                override fun onStatusChanged(provider:String?,status:Int,extras:Bundle?){}
            }
            stopLookup={handler.removeCallbacks(timeout);runCatching{manager.removeUpdates(listener)};Unit}
            handler.postDelayed(timeout,15000)
            manager.requestSingleUpdate(provider,listener,Looper.getMainLooper())
        }catch(e:Exception){finishLocation()}
    }
    private var auth:MethodChannel.Result?=null
    private var exportResult:MethodChannel.Result?=null
    private var exportText:String?=null
    @Deprecated("Android result callback")
    override fun onActivityResult(requestCode:Int,resultCode:Int,data:Intent?){
        super.onActivityResult(requestCode,resultCode,data)
        if(requestCode==86){auth?.success(resultCode==RESULT_OK);auth=null;return}
        if(requestCode!=84)return
        val response=exportResult?:return
        try{
            if(resultCode==RESULT_OK){
                val stream=checkNotNull(contentResolver.openOutputStream(checkNotNull(data?.data)))
                stream.use{ it.write(checkNotNull(exportText).toByteArray()) }
            }
            response.success(resultCode==RESULT_OK)
        }catch(e:Exception){response.error("write","Unavailable",null)}
        finally{exportResult=null;exportText=null}
    }
    private var request:MethodChannel.Result?=null
    private var speech:TextToSpeech?=null
    private val keyStore by lazy {KeyStore.getInstance("AndroidKeyStore").apply{load(null)}}
    private fun crypt(input:Any,seal:Boolean):Any{
        val key=keyStore.getKey("life",null) ?: run {
            check(seal)
            KeyGenerator.getInstance("AES","AndroidKeyStore").apply{
                init(KeyGenParameterSpec.Builder("life",KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT).setBlockModes("GCM").setEncryptionPaddings("NoPadding").build())
            }.generateKey()
        }
        val c=Cipher.getInstance("AES/GCM/NoPadding")
        if(seal){
            c.init(Cipher.ENCRYPT_MODE,key)
            return c.iv+c.doFinal((input as String).toByteArray())
        }
        val bytes=input as ByteArray
        c.init(Cipher.DECRYPT_MODE,key,GCMParameterSpec(128,bytes,0,12))
        return String(c.doFinal(bytes,12,bytes.size-12),Charsets.UTF_8)
    }
    // Let Android draw and focus the window while Flutter prepares its first frame.
    override fun getRenderMode(): RenderMode = RenderMode.texture

    override fun onCreate(state:Bundle?){
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        super.onCreate(state)
    }
    override fun configureFlutterEngine(engine:FlutterEngine){
        super.configureFlutterEngine(engine)
        io.flutter.plugin.common.EventChannel(engine.dartExecutor.binaryMessenger,"life/heading").setStreamHandler(Direction(this))
        MethodChannel(engine.dartExecutor.binaryMessenger,"life/device").setMethodCallHandler { call,r ->
        try {
          when(call.method){
            "pinDigest"->{
                val pin=checkNotNull(call.argument<String>("pin")).toCharArray()
                val salt=checkNotNull(call.argument<String>("salt")).toByteArray()
                Thread {
                    val spec=javax.crypto.spec.PBEKeySpec(pin,salt,600000,256)
                    pin.fill('0')
                    try {
                        val raw=SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
                        val digest=android.util.Base64.encodeToString(raw,android.util.Base64.NO_WRAP)
                        runOnUiThread{r.success(digest)}
                    } catch(e:Exception){runOnUiThread{r.error("pin","Unavailable",null)}}
                    finally{spec.clearPassword()}
                }.start()
            }
            "locate"->{
                check(locationReply==null)
                locationReply=r
                if(checkSelfPermission(android.Manifest.permission.ACCESS_COARSE_LOCATION)==0)locate()
                else try {requestPermissions(arrayOf(android.Manifest.permission.ACCESS_COARSE_LOCATION),85)}catch(e:Exception){finishLocation()}
            }
            "export"->{
                check(exportResult==null)
                val intent=Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type="application/json"
                    putExtra(Intent.EXTRA_TITLE,"planner.json")
                }
                startActivityForResult(intent,84)
                exportText=call.arguments as String
                exportResult=r
            }
            "shareMeals"->{
                val send=Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT,call.arguments as String)
                startActivity(Intent.createChooser(send,null))
                r.success(null)
            }
            "widgetDate"->r.success(getSharedPreferences("clock",0).getBoolean("date",false))
            "setWidgetDate"->{ClockWidget.updateStyle(this,call.arguments==true);r.success(true)}
            "syncWidget"->{
                @Suppress("UNCHECKED_CAST")
                val m = (call.arguments as? Map<String,Any?>).orEmpty()
                ClockWidget.updateSnapshot(this, m)
                r.success(true)
            }
            "consumePending"->{
                val clockPrefs=getSharedPreferences("clock",0)
                val route=clockPrefs.getString("pendingRoute",null)
                if(route!=null) clockPrefs.edit().remove("pendingRoute").apply()
                val alertPrefs=getSharedPreferences("alerts",Context.MODE_PRIVATE)
                val actions=alertPrefs.getStringSet("pendingActions",emptySet()).orEmpty().toList()
                if(actions.isNotEmpty()) alertPrefs.edit().remove("pendingActions").apply()
                r.success(mapOf("route" to route, "actions" to actions))
            }
            "pin"->{
                val manager=android.appwidget.AppWidgetManager.getInstance(this)
                r.success(manager.isRequestPinAppWidgetSupported && manager.requestPinAppWidget(ComponentName(this,ClockWidget::class.java),null,null))
            }
            "forget"->{speech?.stop();ClockWidget.updateStyle(this,false);keyStore.deleteEntry("life");r.success(null)}
            "path"->r.success(noBackupFilesDir.path)
            "zone"->r.success(TimeZone.getDefault().id)
            "seal","open"->r.success(crypt(call.arguments!!,call.method=="seal"))
            "alarms"->{
                val times=call.argument<List<Number>>("times").orEmpty().map{it.toLong()}
                val modes=call.argument<List<Int>>("modes").orEmpty()
                val precise=call.argument<List<Number>>("precise").orEmpty().map{it.toLong()}.toSet()
                r.success(schedule(times,modes,call.argument<String>("body")?:"You have a reminder",precise))
            }
            "auth"->{
                check(auth==null)
                val mgr=getSystemService(KeyguardManager::class.java)!!
                val intent=mgr.createConfirmDeviceCredentialIntent("My Muslim Life",null)
                if(!mgr.isDeviceSecure||intent==null)r.success(false)
                else{startActivityForResult(intent,86);auth=r}
            }
            "settings"->{
                startActivity(Intent(android.provider.Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(android.provider.Settings.EXTRA_APP_PACKAGE,packageName))
                r.success(null)
            }
            "alarmAccess"->r.success(hasAlarmAccess())
            "requestAlarmAccess"->{
                if(Build.VERSION.SDK_INT>=31 && !hasAlarmAccess()){
                    startActivity(Intent(android.provider.Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,android.net.Uri.parse("package:$packageName")))
                }
                r.success(null)
            }
            "batteryStatus"->{
                val pm=getSystemService(android.os.PowerManager::class.java)
                val ignoring=pm?.isIgnoringBatteryOptimizations(packageName)?:true
                val prefs=getSharedPreferences("alerts",Context.MODE_PRIVATE)
                val scheduledCount=prefs.getStringSet("times",emptySet())?.size?:0
                val delivered=prefs.getStringSet("delivered",emptySet()).orEmpty().mapNotNull{it.toLongOrNull()}.sorted()
                r.success(mapOf("manufacturer" to Build.MANUFACTURER,"ignoringBatteryOptimizations" to ignoring,"scheduledCount" to scheduledCount,"deliveredCount" to delivered.size,"lastDeliveredMs" to delivered.lastOrNull()))
            }
            "batterySettings"->{
                startActivity(Intent(android.provider.Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                r.success(null)
            }
            "clearAlerts"->{getSystemService(NotificationManager::class.java)!!.cancelAll();r.success(null)}
            "diagnose"->r.success(allowed(call.arguments as Int))
            "test"->{
                val mode=checkNotNull(call.argument<Int>("mode"))
                val enabled=allowed(mode)
                if(enabled)alert(0L,mode,checkNotNull(call.argument<String>("body")))
                r.success(enabled)
            }
            "allow"->if(Build.VERSION.SDK_INT>=33 && checkSelfPermission("android.permission.POST_NOTIFICATIONS")!=0){
                check(request==null)
                request=r
                requestPermissions(arrayOf("android.permission.POST_NOTIFICATIONS"),82)
            }else r.success(getSystemService(NotificationManager::class.java)!!.areNotificationsEnabled())
            "stop"->{speech?.stop();r.success(null)}
            "speak"->{
                speech?.shutdown()
                val args=call.arguments as List<*>
                speech=TextToSpeech(this){status->
                    val ok=runCatching {
                        check(status==TextToSpeech.SUCCESS)
                        val voice=speech!!.voices.first{!it.isNetworkConnectionRequired && it.locale.language==args[0] && !it.features.contains("notInstalled")}
                        speech!!.setVoice(voice)==0 && speech!!.setSpeechRate((args[2] as Number).toFloat())==0 && speech!!.speak(args[1] as String,TextToSpeech.QUEUE_FLUSH,null,"summary")==0
                    }.getOrDefault(false)
                    r.success(ok)
                }
            }
            else->r.notImplemented()
          }
        } catch(e:Exception){r.error("device","Unavailable",null)}
        }
    }
    override fun onRequestPermissionsResult(code:Int,p:Array<out String>,g:IntArray){
        super.onRequestPermissionsResult(code,p,g)
        if(code==85&&locationReply!=null){if(g.firstOrNull()==0)locate() else finishLocation()}
        if(code==82){request?.success(g.firstOrNull()==0);request=null}
    }
    override fun onPause(){speech?.stop();super.onPause()}
    override fun onStop(){if(stopLookup!=null)finishLocation();super.onStop()}
    override fun onDestroy(){finishLocation();speech?.shutdown();super.onDestroy()}
}

class ClockWidget:android.appwidget.AppWidgetProvider(){
    companion object {
        fun refreshAll(context:Context){
            val manager=android.appwidget.AppWidgetManager.getInstance(context)
            val ids=manager.getAppWidgetIds(ComponentName(context,ClockWidget::class.java))
            if(ids.isNotEmpty())ClockWidget().onUpdate(context,manager,ids)
        }
        fun updateStyle(context:Context,showDate:Boolean){
            context.getSharedPreferences("clock",0).edit().putBoolean("date",showDate).apply()
            refreshAll(context)
        }
        fun updateSnapshot(context:Context,m:Map<String,Any?>){
            val e=context.getSharedPreferences("clock",0).edit()
            (m["nextPrayer"] as? String)?.let{e.putString("nextPrayer",it)}
            (m["countdown"] as? String)?.let{e.putString("countdown",it)}
            (m["cityLabel"] as? String)?.let{e.putString("cityLabel",it)}
            (m["adhkarLabel"] as? String)?.let{e.putString("adhkarLabel",it)}
            (m["adhkarRoute"] as? String)?.let{e.putString("adhkarRoute",it)}
            (m["quranLabel"] as? String)?.let{e.putString("quranLabel",it)}
            (m["quranRoute"] as? String)?.let{e.putString("quranRoute",it)}
            if(m["showDate"] is Boolean) e.putBoolean("date",m["showDate"]==true)
            e.apply()
            refreshAll(context)
        }
    }
    override fun onUpdate(context:Context,manager:android.appwidget.AppWidgetManager,ids:IntArray){
        val view=android.widget.RemoteViews(context.packageName,R.layout.clock)
        val prefs=context.getSharedPreferences("clock",0)
        val showDate=prefs.getBoolean("date",false)
        val nextPrayer=prefs.getString("nextPrayer","Prayer")
        val countdown=prefs.getString("countdown","Tap to view times")
        val city=prefs.getString("cityLabel","")
        val adhkarLabel=prefs.getString("adhkarLabel","Adhkar")
        val adhkarRoute=prefs.getString("adhkarRoute","/tools/adhkar")
        val quranLabel=prefs.getString("quranLabel","Qur'an")
        val quranRoute=prefs.getString("quranRoute","/tools/quran")
        view.setViewVisibility(R.id.clock_date,if(showDate)android.view.View.VISIBLE else android.view.View.GONE)
        view.setTextViewText(R.id.widget_next_prayer,nextPrayer)
        view.setTextViewText(R.id.widget_countdown,if(city.isNullOrEmpty()) countdown else "$countdown · $city")
        view.setTextViewText(R.id.widget_adhkar,adhkarLabel)
        view.setTextViewText(R.id.widget_quran,quranLabel)
        fun launch(req:Int,route:String):PendingIntent = PendingIntent.getActivity(
            context,req,
            Intent(context,MainActivity::class.java).putExtra("life_route",route),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        view.setOnClickPendingIntent(R.id.clock_root,launch(10,"/tools/prayer"))
        view.setOnClickPendingIntent(R.id.widget_adhkar,launch(11,adhkarRoute ?: "/tools/adhkar"))
        view.setOnClickPendingIntent(R.id.widget_quran,launch(12,quranRoute ?: "/tools/quran"))
        manager.updateAppWidget(ids,view)
    }
}
