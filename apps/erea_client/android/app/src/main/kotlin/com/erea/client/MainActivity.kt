package com.erea.client

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.os.Build
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                "erea_orders",
                "Notifications eREA",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Commandes et mises à jour de votre compte eREA"
            }
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.createNotificationChannel(channel)
        }
        super.onCreate(savedInstanceState)
        // L'écran ne s'éteint jamais tant qu'eREA est affichée ; dès qu'on
        // quitte l'app, le téléphone reprend son comportement normal.
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }
}
