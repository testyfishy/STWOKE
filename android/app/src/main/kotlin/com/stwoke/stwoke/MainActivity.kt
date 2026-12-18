package com.stwoke.stwoke

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        const val CHANNEL_NAME = "com.stwoke.stwoke/quick_launch"
        const val METHOD_GET_INITIAL_TRIGGER = "getInitialCodeStrokeTrigger"
        const val METHOD_ON_TRIGGER = "onCodeStrokeTrigger"
        const val ACTION_NEW_CODE_STROKE = "com.stwoke.stwoke.ACTION_NEW_CODE_STROKE"
        const val EXTRA_PAGED_AT_EPOCH_MS = "pagedAtEpochMs"
        private const val DEEP_LINK_SCHEME = "stwoke"
        private const val DEEP_LINK_HOST = "new-code-stroke"
    }

    private var quickLaunchChannel: MethodChannel? = null
    private var pendingColdStartTriggerEpochMs: Long? = null
    private var hasDartConsumedInitialTrigger: Boolean = false

    override fun onCreate(savedInstanceState: Bundle?) {
        // Extract and stamp any widget/deep-link trigger BEFORE super.onCreate so a
        // fast/cached FlutterEngine cannot race ahead and read null.
        val initialTimestamp = extractTriggerTimestamp(intent)
        if (initialTimestamp != null) {
            pendingColdStartTriggerEpochMs = initialTimestamp
            clearTriggerFromIntent(intent)
        }
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        hasDartConsumedInitialTrigger = false
        quickLaunchChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME
        ).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    METHOD_GET_INITIAL_TRIGGER -> {
                        hasDartConsumedInitialTrigger = true
                        val timestamp = pendingColdStartTriggerEpochMs
                        pendingColdStartTriggerEpochMs = null
                        result.success(timestamp)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        // Stamp immediately upon arrival before delegating to super.
        val timestamp = extractTriggerTimestamp(intent)
        if (timestamp != null) {
            clearTriggerFromIntent(intent)
        }
        super.onNewIntent(intent)
        setIntent(intent)

        if (timestamp == null) return

        val channel = quickLaunchChannel
        if (channel != null && hasDartConsumedInitialTrigger) {
            runOnUiThread {
                channel.invokeMethod(
                    METHOD_ON_TRIGGER,
                    timestamp,
                    object : MethodChannel.Result {
                        override fun success(result: Any?) {
                            // Delivered cleanly to Dart listener.
                        }

                        override fun error(
                            errorCode: String,
                            errorMessage: String?,
                            errorDetails: Any?
                        ) {
                            pendingColdStartTriggerEpochMs = timestamp
                        }

                        override fun notImplemented() {
                            // Dart listener not yet registered; re-buffer for cold-start pull.
                            hasDartConsumedInitialTrigger = false
                            pendingColdStartTriggerEpochMs = timestamp
                        }
                    }
                )
            }
        } else {
            pendingColdStartTriggerEpochMs = timestamp
        }
    }

    private fun extractTriggerTimestamp(intent: Intent?): Long? {
        if (intent == null) return null
        if ((intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0) {
            return null
        }

        val isWidgetAction = intent.action == ACTION_NEW_CODE_STROKE
        val uri = intent.data
        val isDeepLink = intent.action == Intent.ACTION_VIEW &&
            uri != null &&
            uri.scheme.equals(DEEP_LINK_SCHEME, ignoreCase = true) &&
            uri.host.equals(DEEP_LINK_HOST, ignoreCase = true)

        if (!isWidgetAction && !isDeepLink) {
            return null
        }

        val stampedMs = intent.getLongExtra(EXTRA_PAGED_AT_EPOCH_MS, -1L)
        return if (stampedMs > 0L) stampedMs else System.currentTimeMillis()
    }

    private fun clearTriggerFromIntent(intent: Intent?) {
        if (intent == null) return
        intent.removeExtra(EXTRA_PAGED_AT_EPOCH_MS)
        if (intent.action == ACTION_NEW_CODE_STROKE || intent.action == Intent.ACTION_VIEW) {
            intent.action = Intent.ACTION_MAIN
            intent.data = null
        }
    }
}
