import { useState } from 'react'
import { doc, serverTimestamp, updateDoc } from 'firebase/firestore'
import DashboardHeader from './components/DashboardHeader'
import IncidentMap from './components/IncidentMap'
import RequestsTable from './components/RequestsTable'
import { useSosRequests } from './hooks/useSosRequests'
import { useNewRequestAlert } from './hooks/useNewRequestAlert'
import { db } from './firebase'

function App() {
  const { requests, loading, error } = useSosRequests()
  const { soundEnabled, soundError, toggleSound, flashingRequestIds } = useNewRequestAlert()
  const activeCount = requests.filter((request) => request.status !== 'resolved').length
  const [writeError, setWriteError] = useState<string | null>(null)
  const [writingRequestIds, setWritingRequestIds] = useState<Set<string>>(() => new Set())

  function setRequestWriting(requestId: string, writing: boolean) {
    setWritingRequestIds((current) => {
      const next = new Set(current)
      if (writing) next.add(requestId)
      else next.delete(requestId)
      return next
    })
  }

  async function acknowledgeRequest(requestId: string) {
    if (!db) {
      setWriteError('Firebase is not configured, so this request could not be updated.')
      return
    }

    setRequestWriting(requestId, true)
    setWriteError(null)
    try {
      await updateDoc(doc(db, 'sos_requests', requestId), {
        status: 'acknowledged',
        acknowledgedAt: serverTimestamp(),
        acknowledgedBy: 'dashboard-responder',
      })
    } catch (cause) {
      setWriteError(
        `Could not acknowledge request ${requestId}: ${cause instanceof Error ? cause.message : 'Unknown write error.'}`,
      )
    } finally {
      setRequestWriting(requestId, false)
    }
  }

  async function resolveRequest(requestId: string) {
    if (!db) {
      setWriteError('Firebase is not configured, so this request could not be updated.')
      return
    }

    setRequestWriting(requestId, true)
    setWriteError(null)
    try {
      await updateDoc(doc(db, 'sos_requests', requestId), {
        status: 'resolved',
      })
    } catch (cause) {
      setWriteError(
        `Could not resolve request ${requestId}: ${cause instanceof Error ? cause.message : 'Unknown write error.'}`,
      )
    } finally {
      setRequestWriting(requestId, false)
    }
  }

  return (
    <main className="dashboard-shell">
      <DashboardHeader
        activeCount={activeCount}
        soundEnabled={soundEnabled}
        soundError={soundError}
        onToggleSound={toggleSound}
      />

      <section className="panel requests-panel" aria-labelledby="requests-title">
        <div className="panel-heading">
          <div>
            <p className="eyebrow">RESPONSE QUEUE</p>
            <h2 id="requests-title">Incoming SOS requests</h2>
          </div>
          <span className="request-total">{requests.length} total</span>
        </div>
        {writeError && <p className="write-error" role="alert">{writeError}</p>}
        <RequestsTable
          requests={requests}
          loading={loading}
          error={error}
          writingRequestIds={writingRequestIds}
          flashingRequestIds={flashingRequestIds}
          onAcknowledge={acknowledgeRequest}
          onResolve={resolveRequest}
        />
      </section>

      <section className="panel map-panel" aria-labelledby="map-title">
        <div className="panel-heading">
          <div>
            <p className="eyebrow">SITUATIONAL VIEW</p>
            <h2 id="map-title">Responder map</h2>
          </div>
          <span className="map-location">Auto-centers on active SOS locations</span>
        </div>
        <IncidentMap requests={requests} />
      </section>
    </main>
  )
}

export default App
