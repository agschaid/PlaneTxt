package fr.rvier.planetxt

import android.content.Context
import android.util.Log
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

object MarkdownParser {
    private const val TAG = "MarkdownParser"
    
    private val EVENT_REGEX =
        Regex("""^\s*[-*+]\s*@(?:([0-9]{1,2}):([0-9]{2}))?\s+(\S.*)$""")
    private val TODO_REGEX = Regex("""^\s*[-*+]\s*\[\s*([xX\s])\s*\]\s+(.+)$""")
    
    private const val MAX_EVENTS = 3
    private const val MAX_TODOS = 5
    
    /**
     * Parse events from content (limit to MAX_EVENTS)
     *
     * An event with no time - "- @ Birthday of Sam" - runs the whole day, so it
     * is listed before the timed ones, which follow by hour. A word that runs
     * into the @ without a space is prose, not an event.
     */
    fun parseEvents(content: String): List<String> {
        val allDay = mutableListOf<String>()
        val timed = mutableListOf<Pair<Int, String>>()

        for (line in content.lines()) {
            val match = EVENT_REGEX.find(line.trim()) ?: continue
            val title = match.groupValues[3].trim()
            if (title.isEmpty()) continue

            val hour = match.groupValues[1].toIntOrNull()
            val minute = match.groupValues[2].toIntOrNull()
            if (hour == null && minute == null) {
                allDay.add(title)
            } else if (hour != null && minute != null && hour <= 23 && minute <= 59) {
                timed.add(
                    hour * 60 + minute to
                        String.format(Locale.US, "%02d:%02d %s", hour, minute, title)
                )
            }
        }

        timed.sortBy { it.first }
        val events = (allDay + timed.map { it.second }).take(MAX_EVENTS)

        Log.d(TAG, "Parsed ${events.size} events")
        return events
    }
    
    /**
     * Parse todos from content (limit to MAX_TODOS)
     */
    fun parseTodos(content: String): List<String> {
        val todos = mutableListOf<String>()
        
        for (line in content.lines()) {
            if (todos.size >= MAX_TODOS) break
            
            val match = TODO_REGEX.find(line.trim())
            if (match != null) {
                val isCompleted = match.groupValues[1].trim().equals("x", ignoreCase = true)
                val text = match.groupValues[2].trim()
                
                if (text.isNotEmpty()) {
                    val status = if (isCompleted) "✓" else "○"
                    val todo = "$status $text"
                    todos.add(todo)
                }
            }
        }
        
        Log.d(TAG, "Parsed ${todos.size} todos")
        return todos
    }
    
    /**
     * Format widget content with structured layout, titles in the
     * language of [context]
     */
    fun formatWidgetContent(context: Context, events: List<String>, todos: List<String>): String {
        val buffer = StringBuilder()
        
        // Events section with icon and styling
        if (events.isNotEmpty()) {
            buffer.appendLine(context.getString(R.string.widget_events_title))
            for (event in events) {
                buffer.appendLine("  ◦ $event")
            }
            buffer.appendLine()
        }
        
        // Tasks section with icon and styling
        if (todos.isNotEmpty()) {
            buffer.appendLine(context.getString(R.string.widget_tasks_title))
            for (task in todos) {
                buffer.appendLine("  $task")
            }
        }
        
        val result = if (buffer.isEmpty()) {
            Log.d(TAG, "No events or tasks found")
            context.getString(R.string.widget_no_events_or_tasks)
        } else {
            buffer.toString().trimEnd()
        }
        
        Log.d(TAG, "Formatted widget content: ${result.length} characters")
        return result
    }
}
