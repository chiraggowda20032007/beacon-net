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
  const { soundEnabled, soundError, enableSound, flashingRequestIds } = useNewRequestAlert()
  const activeCount = requests.filter((request) => request.status !== 'resolved').length
  const [writeError, setWriteError] = useState<string | null>(null)
  const [writingRequestId, setWritingRequestId] = useState<string | null>(null)

  async function acknowledgeRequest(requestId: string) {
    if (!db) {
      setWriteError('Firebase is not configured, so this request could not be updated.')
      return
    }

    setWritingRequestId(requestId)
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
      setWritingRequestId(null)
    }
  }

  async function resolveRequest(requestId: string) {
    if (!db) {
      setWriteError('Firebase is not configured, so this request could not be updated.')
      return
    }

    setWritingRequestId(requestId)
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
      setWritingRequestId(null)
    }
  }

  return (
    <main className="dashboard-shell">
      <DashboardHeader
        activeCount={activeCount}
        soundEnabled={soundEnabled}
        soundError={soundError}
        onEnableSound={enableSound}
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
          writingRequestId={writingRequestId}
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
