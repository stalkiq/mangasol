# MangaSol

A manga creation and sharing app with Instagram-like social features, built with SwiftUI and PencilKit.

## Features

### 🎨 Creation Tools
- **Drawing Canvas**: Full-screen drawing area with PencilKit integration
- **Templates**: Pre-built panel layouts (1, 4, 6, 9 panels)
- **Background Images**: Upload photos as backgrounds with drag, zoom, and rotation
- **Manga Glyphs**: 100+ custom manga-style emojis and Fluent emojis
- **Multi-page Stories**: Create episodes with multiple pages

### 📱 Social Features
- **Feed**: Instagram-style social feed showing user posts
- **Profiles**: User profiles with customizable cover images
- **Follow System**: Follow/unfollow other creators
- **Notifications Hub**: Centralized activity, people, and messaging
- **Direct Messages**: Private conversations between users
- **Real-time Updates**: Live notifications and activity feeds

### 🎯 User Experience
- **Dark/Light Theme**: User-selectable themes with system integration
- **Apple Sign-in**: Secure authentication with Apple ID
- **Account Setup**: Username selection and theme preference
- **Responsive Design**: Optimized for all iPhone sizes

## Technical Stack

### Frontend
- **SwiftUI**: Modern iOS UI framework
- **PencilKit**: Professional drawing and annotation
- **UIKit Integration**: Photo picker and custom delegates
- **Async/Await**: Modern concurrency for smooth performance

### Backend (Planned)
- **AWS Cognito**: User authentication and management
- **API Gateway**: RESTful API endpoints
- **Lambda**: Serverless backend functions
- **DynamoDB**: NoSQL database for user data
- **S3**: Image storage and CDN
- **CloudFront**: Global content delivery
- **SNS/APNs**: Push notifications

### Search (Planned)
- **Algolia/OpenSearch**: Real-time search with relevance scoring
- **Debounced Input**: Optimized search performance

## Project Structure

```
magna23/
├── magna23/
│   ├── AppRootView.swift          # Main app structure and navigation
│   ├── APIClient.swift            # HTTP client for backend communication
│   ├── BuildConfig.swift          # Environment configuration
│   ├── ContentView.swift          # Root content view
│   ├── magna23App.swift          # App entry point
│   └── Assets.xcassets/          # App icons and colors
├── magna23Tests/                  # Unit tests
├── magna23UITests/                # UI tests
└── .gitignore                     # Git ignore rules
```

## Getting Started

### Prerequisites
- Xcode 15.0+
- iOS 18.5+ deployment target
- Apple Developer Account (for production)

### Installation
1. Clone the repository
   ```bash
   git clone https://github.com/yourusername/magna23.git
   cd magna23
   ```

2. Open the project in Xcode
   ```bash
   open magna23/magna23.xcodeproj
   ```

3. Build and run on iOS Simulator or device

### Configuration
- Update `BuildConfig.swift` with your API endpoint when backend is ready
- Configure Apple Sign-in capabilities in Xcode
- Set up push notification certificates for production

## Development Status

### ✅ Completed
- Core UI framework and navigation
- Drawing canvas with PencilKit
- User authentication flow
- Social feed and profile views
- Notifications and messaging hub
- Theme system and settings
- Mock data services

### 🚧 In Progress
- Backend API integration
- Real-time features
- Image upload and storage
- Search functionality

### 📋 Planned
- Production deployment
- Performance optimization
- Analytics and monitoring
- User feedback system

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support

For support and questions:
- Create an issue in this repository
- Contact the development team

---

Built with ❤️ using SwiftUI and modern iOS development practices.
