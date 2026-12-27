# Walkthrough - Undercover Tunisian Derja Game Updates

I have successfully implemented all requested features and fixes for your Tunisian Derja Secret Word game app ("شكون الدخيل؟"):

## Summary of Changes

### 1. Detective-Themed Welcome Page (`WelcomeScreen`)
- **[NEW]** [welcome_screen.dart](file:///C:/Users/majdi/Desktop/game/lib/screens/welcome_screen.dart): Redesigned the welcome page into a detective case board style matching your HTML snippet:
  - Flashlight spotlight effect tracking pointer/touch movements across the case board.
  - 4 suspect cards (أمين، سارة، ياسين، مريم) with silhouette illustrations.
  - Interactive mechanics: Tap once to reveal each suspect's secret word, tap again to accuse the intruder ("تكشف!" stamp when correct).
  - "قضية جديدة" (New Case) button to shuffle cases.
  - Direct actions to access the full game hub and the session scoreboard.
- **[MODIFY]** [main.dart](file:///C:/Users/majdi/Desktop/game/lib/main.dart): Configured `DerjaGameApp` to launch directly into the new detective Welcome Screen.

### 2. Cumulative Scoreboard & Post-Round Standings
- **[MODIFY]** [app_state.dart](file:///C:/Users/majdi/Desktop/game/lib/data/app_state.dart): Added `PlayerScore` model and scoreboard tracking logic (`recordFinishedGameIfNeeded`, cumulative points, wins breakdown, reset options).
- **[NEW]** [scoreboard_screen.dart](file:///C:/Users/majdi/Desktop/game/lib/screens/scoreboard_screen.dart): Created a dedicated scoreboard screen displaying player standings, trophies for top rankings, and win statistics.
- **[MODIFY]** [result_screen.dart](file:///C:/Users/majdi/Desktop/game/lib/screens/result_screen.dart): Automatically records round results and displays the live session scoreboard card immediately after every finished round.

### 3. Setup Page Scroll Reduction
- **[MODIFY]** [setup_screen.dart](file:///C:/Users/majdi/Desktop/game/lib/screens/setup_screen.dart): Replaced the long inline list of all special role switches with a compact, elegant summary card ("الأدوار الخاصة") displaying active role badges and a direct transfer button to `SpecialRolesPage` (`[special_roles_page.dart](file:///C:/Users/majdi/Desktop/game/lib/screens/special_roles_page.dart)`).

### 4. Uniform Card Reveal Sound & Undercover Card Color
- **[MODIFY]** [reveal_screen.dart](file:///C:/Users/majdi/Desktop/game/lib/screens/reveal_screen.dart): Updated card reveal handling to play `GameSfx.reveal` for all player cards uniformly (removing the separate Mr. White sting sound).
- **[MODIFY]** [special_role_ui.dart](file:///C:/Users/majdi/Desktop/game/lib/theme/special_role_ui.dart): Changed Undercover card styling (`RoleVisualX`) from red/terracotta to green (`[Color(0xFF2FE38A), Color(0xFF17C8D6)]`) matching Civilian cards.

### 5. Verification & Tests
- **[MODIFY]** [widget_test.dart](file:///C:/Users/majdi/Desktop/game/test/widget_test.dart): Updated widget test flows to navigate through the welcome screen and special roles management page.
- **Result**: All 64 unit and widget tests pass successfully (`00:17 +64: All tests passed!`).
