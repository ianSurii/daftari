package com.erevu.daftari

import android.Manifest
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    private val methodChannelName = "daftari/notification_listener"
    private val eventChannelName = "daftari/notification_events"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            methodChannelName,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasAccess" -> result.success(hasNotificationAccess())
                "openSettings" -> openNotificationSettings(result)
                "requestSummaryPermission" -> {
                    requestSummaryPermission()
                    result.success(null)
                }
                "updateSummary" -> {
                    try {
                        val receipts = requireNotNull(call.argument<List<Map<String, Any?>>>("receipts"))
                            .map { receipt ->
                                val receivedAt = requireNotNull(receipt["receivedAt"] as? Number).toLong()
                                SummaryReceipt(
                                    requireNotNull(receipt["code"] as? String),
                                    requireNotNull(receipt["amountMinor"] as? Number).toLong(),
                                    receipt["sender"] as? String ?: "",
                                    receivedAt,
                                    (receipt["capturedAt"] as? Number)?.toLong() ?: receivedAt,
                                    requireNotNull(receipt["removed"] as? Boolean),
                                )
                            }
                        PaymentSummaryNotifier.update(this, receipts, call.argument<Boolean>("show") ?: true)
                        result.success(null)
                    } catch (error: Exception) {
                        Log.e("Daftari", "Unable to refresh the payment summary.", error)
                        result.error("SUMMARY_UPDATE_FAILED", error.message, null)
                    }
                }
                "setTrackingPeriod" -> {
                    try {
                        val period = JSONObject(requireNotNull(call.arguments<Map<String, Any?>>()))
                        require(period.has("preset")) { "A tracking period needs a preset." }
                        PaymentSummaryNotifier.setPeriod(this, period)
                        result.success(null)
                    } catch (error: Exception) {
                        Log.e("Daftari", "Unable to save the tracked period.", error)
                        result.error("PERIOD_SAVE_FAILED", error.message, null)
                    }
                }
                "trackingPeriod" -> result.success(PaymentSummaryNotifier.savedPeriod(this))
                "readPending" -> {
                    try {
                        result.success(EncryptedNotificationInbox.pending(this).map { it.toMap() })
                    } catch (error: Exception) {
                        result.error("INBOX_READ_FAILED", error.message, null)
                    }
                }
                "acknowledgePending" -> {
                    val ids = call.argument<List<String>>("ids")
                    if (ids == null) {
                        result.error("INVALID_ARGUMENT", "Notification ids are required.", null)
                    } else {
                        try {
                            EncryptedNotificationInbox.acknowledge(this, ids.toSet())
                            result.success(null)
                        } catch (error: Exception) {
                            result.error("INBOX_ACK_FAILED", error.message, null)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            eventChannelName,
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                NotificationEventStream.sink = events
            }

            override fun onCancel(arguments: Any?) {
                NotificationEventStream.sink = null
            }
        })
    }

    private fun requestSummaryPermission() {
        if (Build.VERSION.SDK_INT >= 33 &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 4102)
        }
    }

    private fun hasNotificationAccess(): Boolean {
        val enabledListeners = Settings.Secure.getString(
            contentResolver,
            "enabled_notification_listeners",
        ).orEmpty()
        val listener = ComponentName(
            this,
            MpesaNotificationListenerService::class.java,
        ).flattenToString()
        return enabledListeners.split(':').any { it.equals(listener, ignoreCase = true) }
    }

    private fun openNotificationSettings(result: MethodChannel.Result) {
        try {
            startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
            result.success(null)
        } catch (error: Exception) {
            Log.e("Daftari", "Unable to open notification access settings.", error)
            result.error("SETTINGS_UNAVAILABLE", error.message, null)
        }
    }
}
