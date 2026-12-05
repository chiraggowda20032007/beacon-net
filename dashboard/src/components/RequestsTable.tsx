import type { SosRequest } from '../types'
import { sortByPriority } from '../priority'
import StatusBadge from './StatusBadge'

interface RequestsTableProps {
  requests: SosRequest[]
  loading: boolean
  error: string | null
  writingRequestId: string | null
  flashingRequestIds: ReadonlySet<string>
  onAcknowledge: (requestId: string) => void
  onResolve: (requestId: string) => void
}

function formatLocationAge(seconds: number): string {
  if (!Number.isFinite(seconds) || seconds < 0) return 'Unknown'
  if (seconds < 60) return `${Math.floor(seconds)}s ago`
  return `${Math.floor(seconds / 60)}m ago`
}

function formatTime(date: Date): string {
  return new Intl.DateTimeFormat(undefined, {
    hour: '2-digit',
    minute: '2-digit',
  }).format(date)
}

function RequestsTable({
  requests,
  loading,
  error,
  writingRequestId,
  flashingRequestIds,
  onAcknowledge,
  onResolve,
}: RequestsTableProps) {
  const sortedRequests = sortByPriority(requests)

  return (
    <div className="table-scroll">
      <table className="requests-table">
        <thead>
          <tr>
            <th scope="col">Patient</th>
            <th scope="col">Emergency</th>
            <th scope="col">Blood group</th>
            <th scope="col">Location age</th>
            <th scope="col">Time</th>
            <th scope="col">Status</th>
            <th scope="col">Actions</th>
          </tr>
        </thead>
        <tbody>
          {error ? (
            <tr>
              <td colSpan={7} role="alert">Firebase error: {error}</td>
            </tr>
          ) : loading ? (
            <tr>
              <td colSpan={7}>Loading SOS requests…</td>
            </tr>
          ) : requests.length === 0 ? (
            <tr>
              <td colSpan={7}>No active SOS requests</td>
            </tr>
          ) : sortedRequests.map((request) => (
            <tr
              key={request.id}
              className={flashingRequestIds.has(request.id) ? 'request-row-new' : undefined}
            >
              <td className="patient-cell">{request.name}</td>
              <td>{request.emergencyType}</td>
              <td>{request.bloodGroup}</td>
              <td>{formatLocationAge(request.locationAgeSeconds)}</td>
              <td>{formatTime(request.createdAt)}</td>
              <td><StatusBadge status={request.status} /></td>
              <td>
                <div className="action-buttons">
                  <button
                    className="action-button action-acknowledge"
                    type="button"
                    disabled={request.status !== 'new' || writingRequestId !== null}
                    onClick={() => onAcknowledge(request.id)}
                  >
                    {writingRequestId === request.id ? 'Saving…' : 'Acknowledge'}
                  </button>
                  <button
                    className="action-button action-resolve"
                    type="button"
                    disabled={request.status === 'resolved' || writingRequestId !== null}
                    onClick={() => onResolve(request.id)}
                  >
                    {writingRequestId === request.id ? 'Saving…' : 'Resolve'}
                  </button>
                </div>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  )
}

export default RequestsTable
