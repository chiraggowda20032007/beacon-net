interface DashboardHeaderProps {
  activeCount: number
  soundEnabled: boolean
  soundError: string | null
  onEnableSound: () => void
}

function DashboardHeader({
  activeCount,
  soundEnabled,
  soundError,
  onEnableSound,
}: DashboardHeaderProps) {
  return (
    <header className="dashboard-header">
      <div className="title-block">
        <p className="eyebrow">BEACONNET · RESPONSE CENTER</p>
        <h1>SOS Responder Dashboard</h1>
      </div>
      <div className="header-status-controls">
        <button
          className="sound-button"
          type="button"
          onClick={() => void onEnableSound()}
          disabled={soundEnabled}
        >
          {soundEnabled ? 'Sound enabled' : 'Enable sound'}
        </button>
        {soundError && <span className="sound-error" role="alert">{soundError}</span>}
        <div className="active-counter" aria-live="polite">
          <span className="active-indicator" aria-hidden="true" />
          <strong>{activeCount} active</strong>
        </div>
      </div>
    </header>
  )
}

export default DashboardHeader
