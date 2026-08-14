# 🎓 CampusAI — AI-Powered Learning Management App

CampusAI is a cross-platform **Flutter** app that brings an AI Teaching Assistant into a full Learning Management System (LMS) experience — with separate, feature-rich dashboards for **Teachers** and **Students**.

Built as a final AI project, CampusAI's centerpiece is a live **AI Chat Tutor** that connects to real LLM providers (Gemini, OpenRouter, Groq) with automatic fallback, and can read and understand content directly from files students upload — PDFs, Word docs, PowerPoint slides, and spreadsheets.

---

## ✨ Features

### 🤖 AI Teacher (Student track)
- Real-time chat with an AI tutor, backed by **Gemini → OpenRouter → Groq**, tried in order for resilience — if one provider is rate-limited or down, the next one takes over automatically
- **File-aware conversations**: attach a `.pptx`, `.docx`, `.xlsx`, `.pdf`, or `.txt` file and the AI reads its actual content client-side before responding, similar to ChatGPT's file upload
- Visual attachment status (✅ read successfully / ⚠️ couldn't be read) so nothing fails silently
- Graceful offline fallback — if no API keys are configured, the assistant still responds using a built-in canned-reply engine, so the app never breaks

### 👩‍🏫 Teacher Dashboard
- Course creation and management
- Assignment creation, submission tracking, and grading
- Project assignments and submission review
- Lecture video and learning resource uploads
- Enrolled student roster and profile/settings management

### 🎓 Student Dashboard
- Course discovery and enrollment
- Assignment and project submission
- Lecture videos and learning resources library
- Notifications and profile settings
- Onboarding flow for new students

### 🎨 Shared
- One unified login screen that routes into the correct dashboard based on account type
- Consistent design system (Poppins/Inter typography, purple-accent theme) across both tracks
- Light and dark mode

---

## 🛠️ Tech Stack

| Layer | Technology |
|---|---|
| Framework | Flutter (Dart) |
| State management | Provider |
| AI / LLM | Gemini API, OpenRouter, Groq (via `http`) |
| Config | `flutter_dotenv` (`.env`) |
| File parsing | `archive` (Office Open XML), `syncfusion_flutter_pdf` (PDF) |
| Data layer | In-memory fake Firestore-style services (see [Architecture](#-architecture)) |

---

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) installed
- A Chrome browser (for `flutter run -d chrome`) or an emulator/device of your choice

### Installation

```bash
git clone https://github.com/<your-username>/campusai-app.git
cd campusai-app
flutter pub get
flutter run -d chrome
```

### Demo accounts

One login screen, two demo accounts (use the shortcut buttons on the login screen, or type them manually):

| Role | Email | Password |
|---|---|---|
| Teacher | `teacher.demo@campusai.test` | `demo1234` |
| Student | `student.demo@campusai.test` | `demo1234` |

### Enabling live AI responses (optional)

The AI Teacher works out of the box with canned replies. To enable **real** LLM responses:

1. Copy `.env.example` to `.env`
2. Add your own API keys for any of: `GEMINI_API_KEY`, `OPENROUTER_API_KEY`, `GROQ_API_KEY`
3. Restart the app

> **Security note:** API keys are loaded from `.env` (excluded from version control via `.gitignore`) but still ship inside the compiled app/web bundle, meaning they can be extracted by anyone inspecting it. This is fine for a demo/prototype — a production deployment should proxy these calls through a backend server so keys never reach the client.

**Optional — PDF parsing:** `syncfusion_flutter_pdf` needs a free Community License key for unrestricted use. Register one at [syncfusion.com](https://www.syncfusion.com/) and call `SyncfusionLicense.registerLicense('YOUR_KEY')` before `runApp()` in `main.dart`. Every other supported format (`.pptx`/`.docx`/`.xlsx`/`.txt`) works without a license key.

---

## 🏗️ Architecture

```
lib/
  core/
    teacher/   → Teacher track's models, services, theme, widgets
    student/   → Student track's models, services, theme, widgets
  features/
    teacher/   → Teacher track's screens (dashboard, courses, assignments, projects, etc.)
    student/   → Student track's screens (dashboard, AI chat, courses, assignments, etc.)
    shared/
      auth/    → Unified login screen, routes by account type
  main.dart    → Wires both tracks' providers into a single app
```

Each track currently runs against its **own** in-memory fake data store (`InMemoryFirestoreService` for Teacher, `FakeFirestoreService` for Student) rather than a shared backend. This was a deliberate design choice: reconciling the two tracks' data schemas is real modeling work that only needs to happen once — at the point a real Firestore backend replaces both fakes — rather than twice.

**Planned next step:** implement a single `FirebaseFirestoreService` behind a shared interface so a course a Teacher publishes appears live in the Student's course catalog, enabling the full loop: *teacher publishes → student enrolls → student submits → teacher grades → student sees the grade.*

---

## 📌 Known Limitations

- Legacy binary formats (`.ppt`, `.doc`, `.xls`) aren't supported for file parsing — only the modern `x`-suffixed formats
- Image attachments aren't read by the AI yet (would require a vision-capable model call)
- Teacher and Student data stores aren't unified — see [Architecture](#-architecture)

---

## 📄 License

This project was built for educational purposes as part of an AI/ML course capstone project.
