package com.example.lockinapp

import android.Manifest
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.pm.PackageManager
import android.provider.CalendarContract
import androidx.core.content.ContextCompat
import java.util.TimeZone

/**
 * Helper native untuk membaca dan menulis Google Calendar melalui Android CalendarContract
 * tanpa dependensi plugin pihak ketiga (kompatibel penuh dengan AGP 9+).
 */
class CalendarHelper(private val context: Context) {

    fun hasPermissions(): Boolean {
        val readGranted = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.READ_CALENDAR
        ) == PackageManager.PERMISSION_GRANTED
        val writeGranted = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.WRITE_CALENDAR
        ) == PackageManager.PERMISSION_GRANTED
        return readGranted && writeGranted
    }

    fun getCalendars(): List<Map<String, Any?>> {
        if (!hasPermissions()) return emptyList()

        val projection = arrayOf(
            CalendarContract.Calendars._ID,
            CalendarContract.Calendars.CALENDAR_DISPLAY_NAME,
            CalendarContract.Calendars.ACCOUNT_NAME,
            CalendarContract.Calendars.ACCOUNT_TYPE,
            CalendarContract.Calendars.CALENDAR_COLOR,
            CalendarContract.Calendars.IS_PRIMARY,
            CalendarContract.Calendars.CALENDAR_ACCESS_LEVEL
        )

        val result = mutableListOf<Map<String, Any?>>()
        val cursor = context.contentResolver.query(
            CalendarContract.Calendars.CONTENT_URI,
            projection,
            "${CalendarContract.Calendars.VISIBLE} = 1",
            null,
            "${CalendarContract.Calendars.IS_PRIMARY} DESC, ${CalendarContract.Calendars.CALENDAR_DISPLAY_NAME} ASC"
        ) ?: return emptyList()

        cursor.use { c ->
            val idIdx = c.getColumnIndex(CalendarContract.Calendars._ID)
            val nameIdx = c.getColumnIndex(CalendarContract.Calendars.CALENDAR_DISPLAY_NAME)
            val accountIdx = c.getColumnIndex(CalendarContract.Calendars.ACCOUNT_NAME)
            val accountTypeIdx = c.getColumnIndex(CalendarContract.Calendars.ACCOUNT_TYPE)
            val colorIdx = c.getColumnIndex(CalendarContract.Calendars.CALENDAR_COLOR)
            val primaryIdx = c.getColumnIndex(CalendarContract.Calendars.IS_PRIMARY)
            val accessIdx = c.getColumnIndex(CalendarContract.Calendars.CALENDAR_ACCESS_LEVEL)

            while (c.moveToNext()) {
                val accessLevel = if (accessIdx >= 0) c.getInt(accessIdx) else 0
                val isWritable = accessLevel >= CalendarContract.Calendars.CAL_ACCESS_CONTRIBUTOR
                val accountName = c.getString(accountIdx) ?: ""
                val accountType = if (accountTypeIdx >= 0) (c.getString(accountTypeIdx) ?: "") else ""
                val isGoogle = accountType == "com.google" || accountName.contains("@gmail.com", ignoreCase = true)
                result.add(
                    mapOf(
                        "id" to c.getLong(idIdx).toString(),
                        "name" to (c.getString(nameIdx) ?: "Kalender"),
                        "accountName" to accountName,
                        "color" to (if (colorIdx >= 0) c.getInt(colorIdx) else 0xFF5B7CFA.toInt()),
                        "isPrimary" to (primaryIdx >= 0 && c.getInt(primaryIdx) == 1),
                        "isWritable" to isWritable,
                        "_isGoogle" to isGoogle
                    )
                )
            }
        }
        // Prioritaskan akun Google/Gmail (dan primary) di urutan paling atas agar tidak default ke "PC Sync"
        result.sortWith(
            compareByDescending<Map<String, Any?>> { it["_isGoogle"] == true }
                .thenByDescending { it["isPrimary"] == true }
        )
        return result.map { it - "_isGoogle" }
    }

    fun getEvents(startMs: Long, endMs: Long): List<Map<String, Any?>> {
        if (!hasPermissions()) return emptyList()

        val uriBuilder = CalendarContract.Instances.CONTENT_URI.buildUpon()
        ContentUris.appendId(uriBuilder, startMs)
        ContentUris.appendId(uriBuilder, endMs)

        val projection = arrayOf(
            CalendarContract.Instances.EVENT_ID,
            CalendarContract.Instances.CALENDAR_ID,
            CalendarContract.Instances.TITLE,
            CalendarContract.Instances.DESCRIPTION,
            CalendarContract.Instances.BEGIN,
            CalendarContract.Instances.END,
            CalendarContract.Instances.ALL_DAY,
            CalendarContract.Instances.EVENT_LOCATION
        )

        val result = mutableListOf<Map<String, Any?>>()
        val cursor = context.contentResolver.query(
            uriBuilder.build(),
            projection,
            null,
            null,
            "${CalendarContract.Instances.BEGIN} ASC"
        ) ?: return emptyList()

        cursor.use { c ->
            val eventIdIdx = c.getColumnIndex(CalendarContract.Instances.EVENT_ID)
            val calIdIdx = c.getColumnIndex(CalendarContract.Instances.CALENDAR_ID)
            val titleIdx = c.getColumnIndex(CalendarContract.Instances.TITLE)
            val descIdx = c.getColumnIndex(CalendarContract.Instances.DESCRIPTION)
            val beginIdx = c.getColumnIndex(CalendarContract.Instances.BEGIN)
            val endIdx = c.getColumnIndex(CalendarContract.Instances.END)
            val allDayIdx = c.getColumnIndex(CalendarContract.Instances.ALL_DAY)
            val locIdx = c.getColumnIndex(CalendarContract.Instances.EVENT_LOCATION)

            while (c.moveToNext()) {
                result.add(
                    mapOf(
                        "id" to c.getLong(eventIdIdx).toString(),
                        "calendarId" to c.getLong(calIdIdx).toString(),
                        "title" to (c.getString(titleIdx) ?: "(Tanpa Judul)"),
                        "description" to (c.getString(descIdx) ?: ""),
                        "startMs" to c.getLong(beginIdx),
                        "endMs" to c.getLong(endIdx),
                        "allDay" to (allDayIdx >= 0 && c.getInt(allDayIdx) == 1),
                        "location" to (c.getString(locIdx) ?: "")
                    )
                )
            }
        }
        return result
    }

    fun createEvent(
        calendarId: Long,
        title: String,
        description: String,
        startMs: Long,
        endMs: Long,
        allDay: Boolean
    ): String? {
        if (!hasPermissions()) return null

        val values = ContentValues().apply {
            put(CalendarContract.Events.CALENDAR_ID, calendarId)
            put(CalendarContract.Events.TITLE, title)
            put(CalendarContract.Events.DESCRIPTION, description)
            put(CalendarContract.Events.DTSTART, startMs)
            put(CalendarContract.Events.DTEND, endMs)
            put(CalendarContract.Events.ALL_DAY, if (allDay) 1 else 0)
            put(CalendarContract.Events.EVENT_TIMEZONE, TimeZone.getDefault().id)
        }

        val uri = context.contentResolver.insert(CalendarContract.Events.CONTENT_URI, values)
        return uri?.lastPathSegment
    }

    fun updateEvent(
        eventId: Long,
        title: String,
        description: String,
        startMs: Long,
        endMs: Long,
        allDay: Boolean
    ): Boolean {
        if (!hasPermissions()) return false

        val values = ContentValues().apply {
            put(CalendarContract.Events.TITLE, title)
            put(CalendarContract.Events.DESCRIPTION, description)
            put(CalendarContract.Events.DTSTART, startMs)
            put(CalendarContract.Events.DTEND, endMs)
            put(CalendarContract.Events.ALL_DAY, if (allDay) 1 else 0)
            put(CalendarContract.Events.EVENT_TIMEZONE, TimeZone.getDefault().id)
        }

        val updateUri = ContentUris.withAppendedId(CalendarContract.Events.CONTENT_URI, eventId)
        val rows = context.contentResolver.update(updateUri, values, null, null)
        return rows > 0
    }

    fun deleteEvent(eventId: Long): Boolean {
        if (!hasPermissions()) return false
        val deleteUri = ContentUris.withAppendedId(CalendarContract.Events.CONTENT_URI, eventId)
        val rows = context.contentResolver.delete(deleteUri, null, null)
        return rows > 0
    }
}
