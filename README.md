Squad Hire – Sports Player Hiring Platform

**Squad Hire** is a web-based sports player hiring platform designed to make it easier for users to discover players and manage sports-related bookings.

The platform provides an interactive interface where users can explore player profiles, view available games, and use booking functionality.

Features

- **Player Profiles:** Explore player details and information.
- **Game Listings:** Browse available games.
- **Booking System:** Manage player and game bookings through an interactive booking interface.
- **User Authentication:** Authentication functionality using Supabase.
- **Responsive UI:** User-friendly interface for different screen sizes.
- **Interactive Components:** Smooth animations and dynamic UI elements.
- **Notifications:** Toast notifications for user interactions.

Technologies Used

| Technology | Purpose |
|---|---|
| React.js | Frontend development |
| TypeScript | Type-safe development |
| Vite | Development and build tool |
| Supabase | Backend services and authentication |
| Framer Motion | UI animations |
| Lucide React | Icons |
| CSS | Styling and responsive design |
| Cloudflare | Web hosting and deployment |
| Git & GitHub | Version control and source code management |

Project Structure

```text
Squad-Hire/
│
├── public/
│
├── src/
│   ├── components/
│   │   ├── BookingModal
│   │   ├── GameCard
│   │   └── PlayerCard
│   │
│   ├── context/
│   │   ├── AuthContext
│   │   └── ToastContext
│   │
│   ├── App.tsx
│   └── supabase.ts
│
├── index.html
├── package.json
├── tsconfig.json
├── vite.config.ts
└── README.md
```

*Note: This is an overview of the main project files, not necessarily the complete directory structure.*

Installation and Setup

Follow these steps to run the project locally.

Clone the Repository

```bash
git clone YOUR_GITHUB_REPOSITORY_URL
```

2. Navigate to the Project Folder

```bash
cd Squad-Hire
```

3. Install Dependencies

```bash
npm install
```

4. Configure Supabase

Create a `.env` file in the root directory and add your Supabase credentials:

```env
VITE_SUPABASE_URL=your_supabase_project_url
VITE_SUPABASE_ANON_KEY=your_supabase_anon_key
```

Do not upload private credentials or service-role keys to GitHub.

5. Start the Development Server

```bash
npm run dev
```

Open the local URL displayed in your terminal to access the application.

Build for Production

To create a production build:

```bash
npm run build
```

To preview the production build:

```bash
npm run preview
```

Deployment

The project is configured for deployment using **Cloudflare** and connected to GitHub for source code management.

Project Objective

The main objective of Squad Hire is to develop a convenient digital platform for sports-related player discovery and booking. It demonstrates modern frontend development, reusable React components, authentication integration, and interactive web application design.

Developer

**Kamalesh R**

BCA Student

Sri Krishna Arts and Science College

License

This project is developed for educational and learning purposes.

---

⭐ If you find this project interesting, consider giving the repository a star!
