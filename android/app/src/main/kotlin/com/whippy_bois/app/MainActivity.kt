package com.whippy_bois.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannels()
    }

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val notificationManager =
                getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

            val channels = listOf(
                NotificationChannel(
                    "high_importance_channel",
                    "High Importance",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "High priority notifications"
                    setShowBadge(true)
                },
                NotificationChannel(
                    "customer_alerts",
                    "Customer Alerts",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Admin/customer facing alerts"
                    setShowBadge(true)
                },
                NotificationChannel(
                    "driver_alerts",
                    "Driver Alerts",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Driver facing alerts"
                    setShowBadge(true)
                },
                NotificationChannel(
                    "driver_tracking",
                    "Driver Tracking",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Shown while you are online so nearby customers can be alerted"
                    setShowBadge(false)
                }
            )

            channels.forEach { channel ->
                notificationManager.createNotificationChannel(channel)
            }
        }
    }
}
