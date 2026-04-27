import { useEffect } from 'react'
import { BrowserRouter } from 'react-router-dom'
import { AppRoutes } from './routes'
import { GazePipeline } from '@/components/GazePipeline'
import { Diagnostics } from '@/components/Diagnostics'
import { useProfileStore } from '@/stores/profileStore'
import { useSettingsStore } from '@/stores/settingsStore'
import { useSentenceStore } from '@/stores/sentenceStore'
import { getSentenceDraft } from '@/services/persistence'

interface NuintalkerTestApi {
  __nuintalker_setActive?: (id: string) => Promise<void>
  __nuintalker_clearAll?: () => Promise<void>
}

export default function App() {
  useEffect(() => {
    let cancelled = false
    void Promise.all([
      useProfileStore.getState().hydrate(),
      useSettingsStore.getState().hydrate(),
      getSentenceDraft().then((words) => useSentenceStore.getState().hydrate(words)),
    ]).then(() => {
      if (cancelled) return
      if (
        import.meta.env.DEV ||
        import.meta.env.MODE === 'test' ||
        import.meta.env.MODE === 'e2e'
      ) {
        const w = window as unknown as NuintalkerTestApi
        w.__nuintalker_setActive = (id: string) => useProfileStore.getState().setActive(id)
        w.__nuintalker_clearAll = async () => {
          await useProfileStore.getState().setActive(null)
        }
      }
    })
    return () => {
      cancelled = true
    }
  }, [])

  return (
    <BrowserRouter>
      <GazePipeline />
      <AppRoutes />
      <Diagnostics />
    </BrowserRouter>
  )
}
