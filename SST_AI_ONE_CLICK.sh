#!/usr/bin/env bash
set -euo pipefail

echo "=== SST AI | Установка бесплатной автономной версии ==="
ROOT="$(pwd)"
if [[ ! -f "$ROOT/settings.gradle.kts" || ! -f "$ROOT/app/src/main/AndroidManifest.xml" ]]; then
  echo "ОШИБКА: открой терминал в корневой папке SST-AI."
  exit 1
fi

PKG_DIR="$ROOT/app/src/main/java/com/sstai/app"
mkdir -p "$PKG_DIR"
FILE="$PKG_DIR/MainActivity.kt"

if [[ -f "$FILE" && ! -f "$FILE.before_one_click_backup" ]]; then
  cp "$FILE" "$FILE.before_one_click_backup"
fi

cat > "$FILE" <<'KOTLIN'
package com.sstai.app

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.speech.RecognizerIntent
import android.speech.tts.TextToSpeech
import androidx.activity.ComponentActivity
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.unit.dp
import org.json.JSONArray
import org.json.JSONObject
import java.util.Locale

data class ChatMessage(val text: String, val fromUser: Boolean)

class MainActivity : ComponentActivity() {
    private var tts: TextToSpeech? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        tts = TextToSpeech(this) { status ->
            if (status == TextToSpeech.SUCCESS) {
                tts?.language = Locale.getDefault()
            }
        }
        setContent { SSTAIApp(onSpeak = { speak(it) }) }
    }

    private fun speak(text: String) {
        tts?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "sst-ai-answer")
    }

    override fun onDestroy() {
        tts?.stop()
        tts?.shutdown()
        super.onDestroy()
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun SSTAIApp(onSpeak: (String) -> Unit) {
    val context = LocalContext.current
    val prefs = remember { context.getSharedPreferences("sst_ai_chat", 0) }
    val messages = remember {
        mutableStateListOf<ChatMessage>().apply {
            val raw = prefs.getString("messages", "[]") ?: "[]"
            try {
                val array = JSONArray(raw)
                for (i in 0 until array.length()) {
                    val item = array.getJSONObject(i)
                    add(ChatMessage(item.optString("text"), item.optBoolean("user")))
                }
            } catch (_: Exception) { }
            if (isEmpty()) add(ChatMessage("Привет! Я SST AI. Чем могу помочь?", false))
        }
    }
    var input by remember { mutableStateOf("") }
    var language by remember { mutableStateOf("Русский") }

    fun saveMessages() {
        val array = JSONArray()
        messages.forEach {
            array.put(JSONObject().put("text", it.text).put("user", it.fromUser))
        }
        prefs.edit().putString("messages", array.toString()).apply()
    }

    fun localAnswer(question: String): String {
        val q = question.lowercase(Locale.ROOT)
        return when {
            q.contains("привет") || q.contains("салам") || q.contains("hello") ->
                "Здравствуйте! Я SST AI. Чем могу помочь?"
            q.contains("время") || q.contains("саат") ->
                "Точное местное время можно посмотреть в строке состояния телефона."
            q.contains("перев") || q.contains("translate") ->
                "Напишите текст и укажите, на какой язык его перевести."
            q.contains("гостиниц") || q.contains("отель") || q.contains("номер") ->
                "Могу помочь составить ответ гостю, перевести сообщение или подготовить текст бронирования."
            q.contains("спасибо") || q.contains("рахмат") || q.contains("thank") ->
                "Пожалуйста! Обращайтесь."
            q.contains("кыргыз") ->
                "Кыргыз тилинде сурооңузду жазыңыз. Мен жөнөкөй жардам бере алам."
            else ->
                "Я получил сообщение: \"$question\". Сейчас работает бесплатный автономный режим: у него нет подключения к настоящей ИИ-модели. Для умных ответов потребуется отдельно подключить ИИ-сервис."
        }
    }

    fun sendMessage() {
        val text = input.trim()
        if (text.isEmpty()) return
        messages.add(ChatMessage(text, true))
        input = ""
        val answer = localAnswer(text)
        messages.add(ChatMessage(answer, false))
        saveMessages()
    }

    val voiceLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.StartActivityForResult()
    ) { result ->
        if (result.resultCode == Activity.RESULT_OK) {
            val spoken = result.data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
                ?.firstOrNull()
            if (!spoken.isNullOrBlank()) input = spoken
        }
    }

    MaterialTheme(
        colorScheme = darkColorScheme(
            primary = Color(0xFF35C8FF),
            secondary = Color(0xFF7B8CFF),
            background = Color(0xFF080D18),
            surface = Color(0xFF111A2B)
        )
    ) {
        Scaffold(
            containerColor = Color(0xFF080D18),
            topBar = {
                TopAppBar(
                    title = {
                        Column {
                            Text("SST AI", color = Color.White)
                            Text("Личный помощник • автономный режим",
                                color = Color(0xFF9AAAC4),
                                style = MaterialTheme.typography.labelSmall)
                        }
                    },
                    actions = {
                        TextButton(onClick = {
                            messages.clear()
                            messages.add(ChatMessage("История очищена. Чем могу помочь?", false))
                            saveMessages()
                        }) { Text("Очистить") }
                    },
                    colors = TopAppBarDefaults.topAppBarColors(
                        containerColor = Color(0xFF0D1423)
                    )
                )
            },
            bottomBar = {
                Column(
                    Modifier.fillMaxWidth().background(Color(0xFF0D1423)).padding(10.dp)
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        OutlinedTextField(
                            value = input,
                            onValueChange = { input = it },
                            modifier = Modifier.weight(1f),
                            placeholder = { Text("Напишите сообщение…") },
                            singleLine = false,
                            maxLines = 4,
                            keyboardOptions = KeyboardOptions(imeAction = ImeAction.Send),
                            keyboardActions = KeyboardActions(onSend = { sendMessage() })
                        )
                        Spacer(Modifier.width(8.dp))
                        Button(onClick = {
                            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                                    RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                                putExtra(RecognizerIntent.EXTRA_LANGUAGE, "ru-RU")
                                putExtra(RecognizerIntent.EXTRA_PROMPT, "Говорите")
                            }
                            try { voiceLauncher.launch(intent) } catch (_: Exception) {
                                messages.add(ChatMessage("На телефоне не найден сервис распознавания речи.", false))
                                saveMessages()
                            }
                        }) { Text("🎙") }
                        Spacer(Modifier.width(4.dp))
                        Button(onClick = { sendMessage() }) { Text("➤") }
                    }
                    Text(
                        "Голосовой ввод зависит от распознавания речи, установленного на телефоне.",
                        color = Color(0xFF8797B2),
                        style = MaterialTheme.typography.labelSmall,
                        modifier = Modifier.padding(top = 5.dp)
                    )
                }
            }
        ) { padding ->
            Column(
                Modifier.fillMaxSize().padding(padding)
                    .background(Color(0xFF080D18))
            ) {
                Row(
                    Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 6.dp),
                    horizontalArrangement = Arrangement.End,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text("Язык интерфейса:", color = Color(0xFF9AAAC4))
                    Spacer(Modifier.width(8.dp))
                    var expanded by remember { mutableStateOf(false) }
                    Box {
                        TextButton(onClick = { expanded = true }) { Text(language) }
                        DropdownMenu(expanded = expanded, onDismissRequest = { expanded = false }) {
                            listOf("Русский", "Кыргызча", "English").forEach {
                                DropdownMenuItem(text = { Text(it) }, onClick = {
                                    language = it
                                    expanded = false
                                })
                            }
                        }
                    }
                }
                LazyColumn(
                    modifier = Modifier.weight(1f).fillMaxWidth(),
                    contentPadding = PaddingValues(12.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    items(messages) { message ->
                        Row(
                            Modifier.fillMaxWidth(),
                            horizontalArrangement = if (message.fromUser) Arrangement.End else Arrangement.Start
                        ) {
                            Column(
                                Modifier.widthIn(max = 310.dp)
                                    .background(
                                        if (message.fromUser) Color(0xFF173B59) else Color(0xFF172235),
                                        RoundedCornerShape(18.dp)
                                    ).padding(12.dp)
                            ) {
                                Text(
                                    message.text,
                                    color = Color.White
                                )
                                if (!message.fromUser) {
                                    TextButton(
                                        onClick = { onSpeak(message.text) },
                                        contentPadding = PaddingValues(top = 4.dp)
                                    ) { Text("🔊 Озвучить") }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
KOTLIN

# Add microphone permission if it is not already present.
MANIFEST="$ROOT/app/src/main/AndroidManifest.xml"
if ! grep -q 'android.permission.RECORD_AUDIO' "$MANIFEST"; then
  python3 - "$MANIFEST" <<'PY'
import sys
from pathlib import Path
p = Path(sys.argv[1])
s = p.read_text(encoding="utf-8")
needle = "<application"
if needle not in s:
    raise SystemExit("Не найден тег <application> в AndroidManifest.xml")
s = s.replace(needle, ' <uses-permission android:name="android.permission.RECORD_AUDIO" />\n' + needle, 1)
p.write_text(s, encoding="utf-8")
PY
fi

echo
echo "Код SST AI установлен."
echo "Это бесплатный автономный демонстрационный режим, НЕ полноценная ИИ-модель."
echo "Голосовое распознавание и озвучивание используют сервисы Android."
echo
echo "Проверяю Gradle-сборку..."
if [[ -x "./gradlew" ]]; then
  ./gradlew assembleDebug
else
  echo "В проекте нет gradlew. Сборка будет выполнена GitHub Actions после отправки изменений."
fi

echo
echo "Сохраняю изменения и отправляю проект на GitHub..."
git add README_RU.md app/src/main/AndroidManifest.xml app/src/main/java/com/sstai/app/MainActivity.kt build.gradle.kts gradle.properties settings.gradle.kts .github
if ! git diff --cached --quiet; then
  git commit -m "Set up SST AI offline assistant"
fi
git push origin main

echo
echo "ГОТОВО: изменения отправлены на GitHub."
echo "Открой GitHub → Actions и проверь результат сборки SST AI."
