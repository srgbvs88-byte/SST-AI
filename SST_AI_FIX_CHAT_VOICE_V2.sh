#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(pwd)"
KOTLIN_FILE="$ROOT/app/src/main/java/com/sstai/app/MainActivity.kt"
MANIFEST="$ROOT/app/src/main/AndroidManifest.xml"

if [[ ! -f "$MANIFEST" || ! -d "$ROOT/app/src/main/java" ]]; then
  echo "ОШИБКА: запусти этот скрипт в корне проекта SST-AI."
  echo "В корне должны быть папки app и файл app/src/main/AndroidManifest.xml."
  exit 1
fi

mkdir -p "$(dirname "$KOTLIN_FILE")"
if [[ -f "$KOTLIN_FILE" ]]; then
  cp "$KOTLIN_FILE" "$KOTLIN_FILE.before_fix_$(date +%Y%m%d_%H%M%S)"
fi

cat > "$KOTLIN_FILE" <<'KOTLIN'
package com.sstai.app

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.speech.RecognizerIntent
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import java.util.Locale

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent { SstAiScreen() }
    }
}

@Composable
private fun SstAiScreen() {
    val context = LocalContext.current
    var input by rememberSaveable { mutableStateOf("") }
    var status by rememberSaveable { mutableStateOf("Готов к работе") }
    val messages = remember {
        mutableStateListOf(
            false to "Привет! Я SST AI. Напиши сообщение или нажми «Голос»."
        )
    }
    val listState = rememberLazyListState()

    fun sendMessage() {
        val text = input.trim()
        if (text.isEmpty()) {
            status = "Сначала напиши сообщение."
            return
        }
        messages.add(true to text)
        input = ""
        messages.add(false to demoReply(text))
        status = "Сообщение обработано локально"
    }

    val speechLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.StartActivityForResult()
    ) { result ->
        if (result.resultCode == Activity.RESULT_OK) {
            val spoken = result.data
                ?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
                ?.firstOrNull()
                .orEmpty()
            if (spoken.isNotBlank()) {
                input = if (input.isBlank()) spoken else "$input $spoken"
                status = "Речь распознана. Нажмите «Отправить»."
            } else {
                status = "Речь не распознана. Попробуйте ещё раз."
            }
        } else {
            status = "Голосовой ввод отменён."
        }
    }

    fun startSpeechRecognition() {
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(
                RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
            )
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, "ru-RU")
            putExtra(RecognizerIntent.EXTRA_PROMPT, "Говорите...")
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
        }
        try {
            speechLauncher.launch(intent)
            status = "Слушаю..."
        } catch (_: Exception) {
            status = "На телефоне нет доступного сервиса распознавания речи."
            Toast.makeText(
                context,
                "Проверьте приложение Google и сервис распознавания речи.",
                Toast.LENGTH_LONG
            ).show()
        }
    }

    val permissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        if (granted) startSpeechRecognition()
        else status = "Разрешение на микрофон не выдано. Можно писать текстом."
    }

    fun requestMicrophoneAndListen() {
        when {
            ContextCompat.checkSelfPermission(
                context, Manifest.permission.RECORD_AUDIO
            ) == PackageManager.PERMISSION_GRANTED -> startSpeechRecognition()
            else -> permissionLauncher.launch(Manifest.permission.RECORD_AUDIO)
        }
    }

    LaunchedEffect(messages.size) {
        if (messages.isNotEmpty()) listState.animateScrollToItem(messages.lastIndex)
    }

    MaterialTheme(colorScheme = darkColorScheme(
        primary = Color(0xFF42C8FF),
        background = Color(0xFF080D18),
        surface = Color(0xFF111B2B)
    )) {
        Surface(
            modifier = Modifier.fillMaxSize(),
            color = Color(0xFF080D18)
        ) {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .imePadding()
                    .padding(16.dp)
            ) {
                Text(
                    text = "SST AI",
                    style = MaterialTheme.typography.headlineLarge,
                    color = Color(0xFF42C8FF)
                )
                Text("Личный голосовой помощник", color = Color.LightGray)
                Spacer(Modifier.height(8.dp))
                Text(status, color = Color(0xFF9DB3C9))
                Spacer(Modifier.height(12.dp))

                LazyColumn(
                    modifier = Modifier
                        .weight(1f)
                        .fillMaxWidth(),
                    state = listState,
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    itemsIndexed(messages) { _, message ->
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = if (message.first)
                                Arrangement.End else Arrangement.Start
                        ) {
                            Surface(
                                color = if (message.first) Color(0xFF123B59)
                                else Color(0xFF172438),
                                shape = RoundedCornerShape(16.dp)
                            ) {
                                Text(
                                    text = message.second,
                                    color = Color.White,
                                    modifier = Modifier
                                        .fillMaxWidth(0.88f)
                                        .padding(12.dp)
                                )
                            }
                        }
                    }
                }

                Spacer(Modifier.height(10.dp))
                OutlinedTextField(
                    value = input,
                    onValueChange = { input = it },
                    modifier = Modifier.fillMaxWidth(),
                    label = { Text("Напишите сообщение") },
                    maxLines = 4
                )
                Spacer(Modifier.height(8.dp))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Button(
                        onClick = { requestMicrophoneAndListen() },
                        modifier = Modifier.weight(1f)
                    ) { Text("Голос") }
                    Button(
                        onClick = { sendMessage() },
                        modifier = Modifier.weight(1f)
                    ) { Text("Отправить") }
                }
            }
        }
    }
}

private fun demoReply(message: String): String {
    val text = message.lowercase(Locale.ROOT)
    return when {
        text.contains("привет") || text.contains("салам") ->
            "Привет! Чем могу помочь?"
        text.contains("время") || text.contains("который час") ->
            "Я пока работаю в демонстрационном режиме и не получаю точное время."
        text.contains("перевод") ->
            "Напиши текст и укажи, на какой язык его перевести."
        text.contains("помоги") ->
            "Конечно. Опиши задачу подробнее, и я постараюсь подсказать."
        else ->
            "Я получил сообщение: «$message». Сейчас SST AI работает в локальном демонстрационном режиме. Для умных ответов нужно отдельно подключить ИИ-сервис."
    }
}
KOTLIN

# Добавляем разрешение на микрофон в манифест, если его ещё нет.
python3 - "$MANIFEST" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
s = p.read_text(encoding="utf-8")
permission = '<uses-permission android:name="android.permission.RECORD_AUDIO" />'
if "android.permission.RECORD_AUDIO" not in s:
    marker = "<application"
    if marker not in s:
        raise SystemExit("Не найден тег <application> в AndroidManifest.xml")
    s = s.replace(marker, permission + "\n    " + marker, 1)
p.write_text(s, encoding="utf-8")
PY

echo
echo "Исправлены экран чата и запрос разрешения на микрофон."
echo "Теперь запускаю сборку APK..."

if [[ -x "$ROOT/gradlew" ]]; then
  "$ROOT/gradlew" assembleDebug
else
  echo "Файл gradlew не найден. APK соберётся через GitHub Actions после отправки изменений."
fi

if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  git add app/src/main/AndroidManifest.xml app/src/main/java/com/sstai/app/MainActivity.kt
  if ! git diff --cached --quiet; then
    git commit -m "Fix chat send and microphone permission"
    git push origin main
    echo "Изменения отправлены на GitHub."
  else
    echo "Изменений для отправки нет."
  fi
else
  echo "Git не найден. Файлы исправлены локально, но не отправлены на GitHub."
fi

echo
echo "ГОТОВО. Открой GitHub → Actions и проверь последнюю сборку."
echo "Важно: ответы пока демонстрационные, настоящий ИИ ещё не подключён."
