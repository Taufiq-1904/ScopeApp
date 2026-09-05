# ScopeApp

**Mobile network monitoring for hospital IT operations**

ScopeApp is an Android application that helps network administrators monitor infrastructure without being tied to a desktop dashboard. It was developed during an internship at **Slamet Riyadi Hospital, Surakarta**, after observing that network monitoring was less practical when administrators were working away from their desks.

The app presents device status and time-series metrics in a mobile-friendly interface. It connects a Flutter client to a containerized monitoring stack built with Prometheus, Grafana, Node.js, and Docker.

> ScopeApp is an internship prototype and operational support tool. It does not process patient or clinical data.

## Why I Built It

The hospital's IT team relied primarily on desktop-based monitoring. That workflow made quick checks inconvenient when administrators were moving between rooms or handling other tasks around the hospital.

ScopeApp was designed to make essential monitoring information:

- accessible from an Android device;
- easier to scan through a focused mobile interface;
- available without repeatedly opening a desktop dashboard; and
- useful for early identification of unavailable services or devices.

## My Role

I worked as the **Full-Stack Mobile Developer for the Network Monitoring System**, covering:

- requirements analysis with the hospital's IT environment in mind;
- mobile UI and application flow design;
- Flutter application development;
- Node.js REST API development and integration;
- Prometheus and Grafana configuration;
- Docker-based service orchestration; and
- black-box, integration, and Android compatibility testing.

## Core Features

- Mobile monitoring dashboard
- Network device and service status
- CPU, memory, disk, network, and uptime metrics
- Time-series metric visualization
- Detailed monitoring view
- Manual data refresh
- Graceful unavailable-service state
- Responsive Android interface

## System Architecture

```mermaid
flowchart TD
    T["Monitored targets"] -->|Metrics| P["Prometheus"]
    P --> G["Grafana dashboards"]
    P --> A["Node.js REST API"]
    A -->|JSON responses| F["ScopeApp - Flutter"]
```

- **Prometheus** collects and stores time-series monitoring metrics.
- **Grafana** provides a web dashboard for detailed visualization and validation.
- **Node.js REST API** exposes monitoring data in a mobile-friendly format.
- **Flutter** presents essential information to administrators on Android devices.
- **Docker Compose** keeps the monitoring services isolated and reproducible.

## Technology Stack

| Layer | Technology | Purpose |
| --- | --- | --- |
| Mobile | Flutter, Dart | Android application and responsive UI |
| API | Node.js, Express.js | REST endpoints for monitoring data |
| Monitoring | Prometheus | Metric collection and time-series storage |
| Visualization | Grafana | Monitoring dashboards and graphs |
| Infrastructure | Docker, Docker Compose | Container orchestration |
| Testing | Postman, black-box testing | API, feature, and integration validation |
| Version control | Git, GitHub | Source-code management |

## API Overview

The prototype API provides focused monitoring resources for the mobile client:

```text
GET /cpu
GET /memory
GET /network
GET /disk
GET /uptime
```

Endpoint names or response structures may differ between development environments. Configure the API base URL in the Flutter project before running the application.

## Running the Project

### Prerequisites

- Flutter SDK
- Android Studio or a physical Android device
- Docker and Docker Compose
- Node.js and npm

### 1. Start the monitoring services

```bash
docker compose up -d
```

By default, the stack commonly exposes Prometheus on port `9090` and Grafana on port `3000`. Check `docker-compose.yml` for the configuration used by your environment.

### 2. Start the REST API

```bash
cd backend
npm install
npm start
```

### 3. Run the Flutter application

```bash
flutter pub get
flutter run
```

When using an Android emulator, a service running on the host machine can usually be reached through `10.0.2.2`. A physical device must use an address reachable on the same network.

## Validation

The prototype was evaluated using black-box testing across three areas:

| Area | Validated scenarios | Result |
| --- | --- | --- |
| Mobile features | Launch, dashboard, graphs, refresh, and navigation | Passed |
| System integration | Docker services, Prometheus targets, Grafana data source/dashboard, and mobile data display | Passed |
| Android compatibility | Installation, responsive layout, service connection, app response, and unavailable-service handling | Passed |

## Product Process

The project followed a prototype-based development process:

1. Observed the existing monitoring workflow.
2. Identified accessibility and efficiency problems.
3. Defined the administrator's core monitoring needs.
4. Designed the system architecture, UML flows, and mobile interface.
5. Implemented and integrated the application and monitoring services.
6. Tested the complete workflow and refined the prototype.

This process kept the mobile experience focused on information administrators need for quick checks, rather than reproducing every control from the desktop dashboard.

## Current Limitations

- The current build targets Android.
- Deployment depends on network access to the configured monitoring services.
- Authentication and role-based access control are not yet implemented.
- Automatic push notifications are planned but are not part of the validated prototype.
- The prototype was validated in a limited internship environment and is not positioned as a production incident-response platform.

## Future Improvements

- Secure authentication and role-based access
- Push notifications for device or service downtime
- Support for more network devices and exporters
- Configurable alert thresholds
- Improved historical analysis and incident context
- iOS support and broader device testing

## Project Context

ScopeApp was created as an individual internship project for the Informatics program at UPN "Veteran" Yogyakarta, based on work conducted with the IT unit of Slamet Riyadi Hospital, Surakarta.

**Developer:** Taufiq Candra Kurniawan  
**Role:** Full-Stack Mobile Developer - Network Monitoring System  
**Project type:** Internship project / mobile monitoring prototype

## License and Data Notice

This repository is intended for educational and portfolio purposes. Infrastructure addresses, credentials, internal topology details, and other sensitive hospital information must not be committed to the public repository. Use environment variables and sanitized sample data for demonstrations.
