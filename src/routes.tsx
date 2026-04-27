import { Navigate, Route, Routes } from 'react-router-dom'
import { HomeScreen } from '@/screens/Home'
import { SettingsScreen } from '@/screens/Settings'
import { CalibrationScreen } from '@/screens/Calibration'
import { OnboardingScreen } from '@/screens/Onboarding'
import { useProfileStore } from '@/stores/profileStore'

function RequireProfile({ children }: { children: React.ReactNode }) {
  const active = useProfileStore((s) => s.active)
  const hydrated = useProfileStore((s) => s.hydrated)
  if (!hydrated) return null
  if (active === null) return <Navigate to="/onboarding" replace />
  return <>{children}</>
}

export function AppRoutes() {
  return (
    <Routes>
      <Route
        path="/"
        element={
          <RequireProfile>
            <HomeScreen />
          </RequireProfile>
        }
      />
      <Route path="/onboarding" element={<OnboardingScreen />} />
      <Route path="/settings" element={<SettingsScreen />} />
      <Route path="/calibration" element={<CalibrationScreen />} />
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  )
}
