# binary-quest
#global hackathon

🚨 BeaconNet

Connecting Lives Beyond Network Boundaries
![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)
![React](https://img.shields.io/badge/React-20232A?style=for-the-badge&logo=react&logoColor=61DAFB)
![TypeScript](https://img.shields.io/badge/TypeScript-3178C6?style=for-the-badge&logo=typescript&logoColor=white)
![Hackathon](https://img.shields.io/badge/Global-Hackathon-purple?style=for-the-badge)
![Status](https://img.shields.io/badge/Status-Prototype-orange?style=for-the-badge)

🌐 Overview

BeaconNet is an emergency SOS communication prototype designed to bridge communication gaps in areas with limited or unavailable internet connectivity.

Developed as part of a global hackathon, BeaconNet combines nearby device-to-device mesh communication, cloud synchronization and a responder dashboard to help emergency information reach responders.

🎯 Problem Statement

During emergencies, unreliable internet connectivity can prevent people from communicating with emergency responders.

BeaconNet aims to address this challenge by relaying SOS requests through nearby devices until an internet-connected gateway becomes available.

✨ Key Features

- 🚨 Emergency SOS request generation
- 📡 Nearby device-to-device mesh communication
- 📴 Offline SOS relaying
- 🔄 Persistent request queue and automatic upload retries
- ☁️ Firebase Cloud Firestore integration
- 🗺️ Map-based responder dashboard
- 🏥 Emergency medical information sharing
- ✅ SOS acknowledgement and resolution tracking
- 🔗 Unique request identification

⚙️ How It Works

1. A user generates an emergency SOS request.
2. Nearby devices relay the SOS packet through the mesh network.
3. An internet-connected gateway receives the request.
4. The request is synchronized with Firebase Cloud Firestore.
5. Emergency information becomes available on the responder dashboard.
6. Acknowledgement and resolution updates are communicated back through the mesh.

🛠️ Technology Stack

Component| Technology
Mobile application| Flutter
Programming language| Dart
Mesh communication| Nearby Connections
Backend| Firebase
Cloud database| Cloud Firestore
Web dashboard| React
Web development| TypeScript, Vite
Map visualization| Leaflet
Local storage| SharedPreferences
Version control| Git & GitHub

🚑 Emergency Categories

- Cardiac emergencies
- Accidents
- Pregnancy-related emergencies
- Other emergencies

📂 Project Structure

- "lib/" — Flutter application source code
- "lib/controllers/" — Application controllers
- "lib/models/" — Data models
- "lib/screens/" — User interface screens
- "lib/services/" — Mesh and Firebase services
- "dashboard/" — Web-based responder dashboard
- "android/" — Android configuration
- "docs/" — Technical documentation
- "test/" — Application testing
- "firestore.rules" — Firestore access rules

🚀 Getting Started

Prerequisites

- Flutter SDK
- Dart SDK
- Android Studio or VS Code
- Node.js and npm
- Firebase project configuration

Clone the Repository

"git clone https://github.com/chiraggowda20032007/beacon-net.git"

"cd beacon-net"

Run the Mobile Application

"flutter pub get"

"flutter run"

Run the Web Dashboard

"cd dashboard"

"npm install"

"npm run dev"

Configure Firebase for your development environment before testing cloud synchronization.

🔮 Future Enhancements

- Secure responder authentication
- Improved mesh network reliability
- Enhanced emergency prioritization
- Real-time GPS integration
- Multilingual accessibility
- Production-ready data protection
- Integration with authorized emergency services

⚠️ Development Status

BeaconNet is currently a hackathon prototype intended for demonstration and development purposes.

The current demo uses test patient information, fixed demonstration coordinates and temporary Firestore access rules. Do not use real patient information or rely on this prototype as a replacement for official emergency services.

👥 Contributors

Developed collaboratively by the hackathon project team.

"View all contributors" (https://github.com/chiraggowda20032007/beacon-net/graphs/contributors)

⭐ Support the Project

If you find this project interesting, consider starring the repository and sharing your feedback.

---

BeaconNet — Because connectivity should never stand between a person and help.

Built with innovation, teamwork and a vision for a safer connected world.
