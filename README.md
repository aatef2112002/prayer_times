الكود اهو، حطه في C:\dev\prayer_times\README.md

# Prayer Times — مواقيت الصلاة

Live: https://aatef2112002.github.io/prayer_times/

A Flutter web app that shows the daily prayer times for any city, fetched live from the Aladhan REST API.

## Features

- Fetches live prayer times from a public REST API with no key, parses the JSON and shows Fajr to Isha.
- Shows the Hijri date next to the city.
- Search by city and country, with pull to refresh.
- Handles loading, network failure and retry states explicitly.
- Full Arabic interface with RTL layout.

## Tech

Flutter - http - intl - flutter_localizations - GitHub Pages for the web build.

## Run locally

flutter pub get
flutter run -d chrome