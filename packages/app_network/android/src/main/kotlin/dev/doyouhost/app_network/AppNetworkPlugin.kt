package dev.doyouhost.app_network

import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

private const val CHANNEL = "dev.doyouhost.app_network"

/** One instance per engine, so every engine has its own callbacks. */
class AppNetworkPlugin : FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {
    private val main = Handler(Looper.getMainLooper())
    private lateinit var binding: FlutterPlugin.FlutterPluginBinding
    private lateinit var methods: MethodChannel
    private lateinit var events: EventChannel
    private lateinit var changes: NetworkChanges
    private lateinit var location: LocationPermission
    private var activityBinding: ActivityPluginBinding? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        this.binding = binding
        location = LocationPermission(binding.applicationContext)
        changes = NetworkChanges(binding.applicationContext, main)
        methods = MethodChannel(binding.binaryMessenger, CHANNEL)
        methods.setMethodCallHandler(this)
        events = EventChannel(binding.binaryMessenger, "$CHANNEL/changes")
        events.setStreamHandler(changes)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        changes.stop()
        methods.setMethodCallHandler(null)
        events.setStreamHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "readWifi" -> readWifi(binding.applicationContext, main, result::success)
            "status" -> result.success(location.status())
            "request" -> location.request(result)
            "requestBackground" -> location.requestBackground(result)
            "openAppSettings" -> result.success(location.openAppSettings())
            "openLocationSettings" -> result.success(location.openLocationSettings())
            else -> result.notImplemented()
        }
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activityBinding = binding
        location.attach(binding.activity)
        binding.addRequestPermissionsResultListener(location)
    }

    override fun onDetachedFromActivity() {
        activityBinding?.removeRequestPermissionsResultListener(location)
        activityBinding = null
        location.detach(recreating = false)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activityBinding?.removeRequestPermissionsResultListener(location)
        activityBinding = null
        location.detach(recreating = true)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)
}
