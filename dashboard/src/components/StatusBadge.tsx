import type { Status } from '../types'

interface StatusBadgeProps {
  status: Status
}

function StatusBadge({ status }: StatusBadgeProps) {
  const label = status[0].toUpperCase() + status.slice(1)

  return <span className={`status-badge status-${status}`}>{label}</span>
}

export default StatusBadge
