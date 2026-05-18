"use client";

import React, { useState, useEffect } from "react";

// Inline SVG Icons
const CloudIcon = () => (
  <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="M17.5 19A3.5 3.5 0 0 0 21 15.5c0-2.79-2.54-4.5-5-4.5-.47 0-.89.09-1.3.26A5 5 0 0 0 5 13c0 2.2 1.8 4 4 4h8.5Z"/></svg>
);

const TerminalIcon = () => (
  <svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><polyline points="4 17 10 11 4 5"/><line x1="12" y1="19" x2="20" y2="19"/></svg>
);

const GitIcon = () => (
  <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><circle cx="18" cy="18" r="3"/><circle cx="6" cy="6" r="3"/><circle cx="6" cy="18" r="3"/><path d="M18 15V9a4 4 0 0 0-4-4H9"/><path d="M6 9v6"/></svg>
);

const DockerIcon = () => (
  <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="M22 12.5c0-1-.8-1.5-1.5-1.5h-2.3c-.3-1.1-.9-2.1-1.7-2.9l1.6-1.6c.4-.4.4-1 0-1.4s-1-.4-1.4 0l-1.6 1.6c-.8-.8-1.8-1.4-2.9-1.7V2.5C12.5 1.8 12 1 11 1s-1.5.8-1.5 1.5v2.3c-1.1.3-2.1.9-2.9 1.7L5 4.9c-.4-.4-1-.4-1.4 0s-.4 1 0 1.4l1.6 1.6c-.8.8-1.4 1.8-1.7 2.9H1.5C.8 10.8 0 11.3 0 12.3s.8 1.5 1.5 1.5h2.3c.3 1.1.9 2.1 1.7 2.9l-1.6 1.6c-.4.4-.4 1 0 1.4s1 .4 1.4 0l1.6-1.6c.8.8 1.8 1.4 2.9 1.7v2.3c0 1 .5 1.5 1.5 1.5s1.5-.8 1.5-1.5v-2.3c1.1-.3 2.1-.9 2.9-1.7l1.6 1.6c.4.4 1 .4 1.4 0s.4-1 0-1.4l-1.6-1.6c.8-.8 1.4-1.8 1.7-2.9h2.3c1 0 1.5-.5 1.5-1.5Z"/></svg>
);

const ExternalLinkIcon = () => (
  <svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/><polyline points="15 3 21 3 21 9"/><line x1="10" y1="14" x2="21" y2="3"/></svg>
);

export default function Home() {
  // Read environment variable with default fallbacks
  const env = process.env.NEXT_PUBLIC_APP_ENV || "development";
  const commitSha = process.env.NEXT_PUBLIC_COMMIT_SHA || "b1a5e78c90df88e1a12bc20e260f0bd2b10a2";
  const branchName = process.env.NEXT_PUBLIC_BRANCH_NAME || "develop";
  const buildTime = process.env.NEXT_PUBLIC_BUILD_TIME || new Date().toLocaleString();

  // State for interactive console simulation
  const [terminalLogs, setTerminalLogs] = useState<string[]>([
    "System initialized. Ready for operations.",
    "Target Cloud Run platform: Online.",
  ]);
  const [isRunningDiag, setIsRunningDiag] = useState(false);
  const [isSimulatingDeploy, setIsSimulatingDeploy] = useState(false);
  const [deployStep, setDeployStep] = useState(0);

  // Capitalize environment for display
  const displayEnv = env.charAt(0).toUpperCase() + env.slice(1);

  // Run cloud diagnostic check simulation
  const startDiagnostics = () => {
    if (isRunningDiag) return;
    setIsRunningDiag(true);
    setTerminalLogs((prev) => [...prev, `[${new Date().toLocaleTimeString()}] -> Starting Cloud Run diagnostics...`]);

    const logs = [
      "Connecting to GCP gcr.io artifact endpoint...",
      "Status Code: 200 OK. Auth credentials verified via WIF.",
      "Pinging Cloud Run service revision instance...",
      `Latency: ${Math.floor(Math.random() * 40) + 10}ms | Response Status: Healthy`,
      "Verifying CPU Allocation & Memory Footprint...",
      "Allocated: 512MB RAM | Current Usage: 84MB (16.4%)",
      "Diagnostics complete. All systems fully operational."
    ];

    logs.forEach((log, index) => {
      setTimeout(() => {
        setTerminalLogs((prev) => [...prev, `[${new Date().toLocaleTimeString()}] -> ${log}`]);
        if (index === logs.length - 1) {
          setIsRunningDiag(false);
        }
      }, (index + 1) * 800);
    });
  };

  // Run pipeline deploy simulation
  const runDeploySimulation = () => {
    if (isSimulatingDeploy) return;
    setIsSimulatingDeploy(true);
    setDeployStep(1);

    setTimeout(() => setDeployStep(2), 1500); // Docker build
    setTimeout(() => setDeployStep(3), 3000); // Artifact registry push
    setTimeout(() => setDeployStep(4), 4500); // Cloud Run deploy
    setTimeout(() => {
      setDeployStep(5);
      setTerminalLogs((prev) => [
        ...prev,
        `[${new Date().toLocaleTimeString()}] -> [CI/CD SIMULATOR] Successfully built, pushed and deployed commit ${commitSha.slice(0, 7)} to Cloud Run!`
      ]);
      setTimeout(() => {
        setIsSimulatingDeploy(false);
        setDeployStep(0);
      }, 2000);
    }, 6000);
  };

  // Effect to set the dataset attribute on the html element for environment themes
  useEffect(() => {
    document.documentElement.setAttribute("data-env", env);
  }, [env]);

  return (
    <div className="min-h-screen relative flex flex-col justify-between">
      {/* Decorative Glowing Orbs */}
      <div className="ambient-glow-1"></div>
      <div className="ambient-glow-2"></div>

      {/* Main Content Container */}
      <main className="container flex-grow">
        {/* Top Navbar */}
        <header style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: "3rem" }}>
          <div style={{ display: "flex", alignItems: "center", gap: "0.75rem" }}>
            <div style={{ color: "var(--primary)", display: "flex", alignItems: "center" }}>
              <CloudIcon />
            </div>
            <span style={{ fontSize: "1.25rem", fontWeight: 700, letterSpacing: "-0.03em" }}>
              DevOps<span style={{ color: "var(--primary)" }}>Platform</span>
            </span>
          </div>

          <div className="env-badge">
            <span className="pulse-dot"></span>
            {displayEnv} Server
          </div>
        </header>

        {/* Hero Dashboard Section */}
        <section style={{ marginBottom: "3.5rem", textAlign: "center" }}>
          <h1 style={{ fontSize: "clamp(2.25rem, 5vw, 3.5rem)", fontWeight: 800, letterSpacing: "-0.04em", lineHeight: 1.1, marginBottom: "1rem" }}>
            Serverless Next.js on <span style={{ background: "linear-gradient(135deg, var(--primary), var(--secondary))", WebkitBackgroundClip: "text", WebkitTextFillColor: "transparent" }}>GCP Cloud Run</span>
          </h1>
          <p style={{ color: "var(--text-muted)", fontSize: "1.125rem", maxWidth: "600px", margin: "0 auto 2rem auto", lineHeight: 1.6 }}>
            A fully automated Git-driven enterprise pipeline. Push code to your branch and watch it deploy instantly to serverless compute.
          </p>
        </section>

        {/* Interactive KPI Cards Grid */}
        <section className="grid grid-cols-3" style={{ marginBottom: "2.5rem" }}>
          
          {/* Card 1: Env Diagnostic Metrics */}
          <div className="dashboard-card glow-card-top">
            <h3 style={{ fontSize: "1.125rem", fontWeight: 700, marginBottom: "1.25rem", display: "flex", alignItems: "center", gap: "0.5rem" }}>
              <span style={{ color: "var(--primary)" }}><CloudIcon /></span> Environment Metrics
            </h3>
            <table className="meta-table">
              <tbody>
                <tr>
                  <td className="label">Environment</td>
                  <td className="value" style={{ color: "var(--primary)" }}>{env.toUpperCase()}</td>
                </tr>
                <tr>
                  <td className="label">Target Zone</td>
                  <td className="value">us-central1 (Iowa)</td>
                </tr>
                <tr>
                  <td className="label">Platform Host</td>
                  <td className="value">Cloud Run (v2)</td>
                </tr>
                <tr>
                  <td className="label">Scaling Config</td>
                  <td className="value">0 to 10 instances</td>
                </tr>
                <tr>
                  <td className="label">Service Health</td>
                  <td className="value" style={{ color: "var(--success)" }}>99.98% / Healthy</td>
                </tr>
              </tbody>
            </table>
          </div>

          {/* Card 2: Git Metadata Card */}
          <div className="dashboard-card glow-card-top">
            <h3 style={{ fontSize: "1.125rem", fontWeight: 700, marginBottom: "1.25rem", display: "flex", alignItems: "center", gap: "0.5rem" }}>
              <span style={{ color: "var(--primary)" }}><GitIcon /></span> CI/CD Metadata
            </h3>
            <table className="meta-table">
              <tbody>
                <tr>
                  <td className="label">Git Branch</td>
                  <td className="value" style={{ color: "var(--primary)" }}>{branchName}</td>
                </tr>
                <tr>
                  <td className="label">Commit Hash</td>
                  <td className="value" title={commitSha}>{commitSha.slice(0, 8)}</td>
                </tr>
                <tr>
                  <td className="label">Build Origin</td>
                  <td className="value">GitHub Actions</td>
                </tr>
                <tr>
                  <td className="label">Build Date</td>
                  <td className="value" style={{ fontSize: "0.75rem" }}>{buildTime}</td>
                </tr>
                <tr>
                  <td className="label">Sync Status</td>
                  <td className="value" style={{ color: "var(--success)" }}>Synchronized</td>
                </tr>
              </tbody>
            </table>
          </div>

          {/* Card 3: Cloud Architecture Blueprint */}
          <div className="dashboard-card glow-card-top">
            <h3 style={{ fontSize: "1.125rem", fontWeight: 700, marginBottom: "1.25rem", display: "flex", alignItems: "center", gap: "0.5rem" }}>
              <span style={{ color: "var(--primary)" }}><DockerIcon /></span> GCP Architecture
            </h3>
            <table className="meta-table">
              <tbody>
                <tr>
                  <td className="label">Registry Repo</td>
                  <td className="value" style={{ fontSize: "0.75rem" }}>nextjs-app/docker</td>
                </tr>
                <tr>
                  <td className="label">Auth Method</td>
                  <td className="value">OIDC Federation</td>
                </tr>
                <tr>
                  <td className="label">Static Secrets</td>
                  <td className="value" style={{ color: "var(--success)" }}>None (Zero-Key)</td>
                </tr>
                <tr>
                  <td className="label">Container Base</td>
                  <td className="value">Node:20-Alpine</td>
                </tr>
                <tr>
                  <td className="label">Build Mode</td>
                  <td className="value">Standalone Mode</td>
                </tr>
              </tbody>
            </table>
          </div>
        </section>

        {/* Live Simulation Console */}
        <section className="grid grid-cols-2" style={{ marginBottom: "2.5rem" }}>
          
          {/* Diagnostic Console Panel */}
          <div className="dashboard-card" style={{ display: "flex", flexDirection: "column", justifyContent: "space-between" }}>
            <div>
              <h3 style={{ fontSize: "1.125rem", fontWeight: 700, marginBottom: "0.5rem", display: "flex", alignItems: "center", gap: "0.5rem" }}>
                <TerminalIcon /> Diagnostic Console
              </h3>
              <p style={{ color: "var(--text-muted)", fontSize: "0.875rem", marginBottom: "1.25rem" }}>
                Execute active ping queries and resource footprint audits to verify Cloud Run instance telemetry.
              </p>
              
              {/* Simulated Terminal Screen */}
              <div style={{
                background: "#030712",
                border: "1px solid rgba(255,255,255,0.06)",
                borderRadius: "10px",
                padding: "1rem",
                fontFamily: "var(--font-geist-mono), monospace",
                fontSize: "0.813rem",
                color: "#10b981",
                height: "170px",
                overflowY: "auto",
                boxShadow: "inset 0 2px 8px rgba(0,0,0,0.8)"
              }}>
                {terminalLogs.map((log, i) => (
                  <div key={i} style={{ marginBottom: "0.35rem", opacity: i === terminalLogs.length - 1 ? 1 : 0.7 }}>
                    <span style={{ color: "var(--primary)" }}>&gt;</span> {log}
                  </div>
                ))}
              </div>
            </div>
            
            <div style={{ marginTop: "1.25rem" }}>
              <button 
                onClick={startDiagnostics} 
                disabled={isRunningDiag} 
                className="btn-primary" 
                style={{ width: "100%" }}
              >
                {isRunningDiag ? "Diagnosing..." : "Run Active Diagnostic Check"}
              </button>
            </div>
          </div>

          {/* CI/CD Pipeline Simulator */}
          <div className="dashboard-card" style={{ display: "flex", flexDirection: "column", justifyContent: "space-between" }}>
            <div>
              <h3 style={{ fontSize: "1.125rem", fontWeight: 700, marginBottom: "0.5rem", display: "flex", alignItems: "center", gap: "0.5rem" }}>
                Pipeline Live Visualizer
              </h3>
              <p style={{ color: "var(--text-muted)", fontSize: "0.875rem", marginBottom: "1.5rem" }}>
                Simulate a code push to the <span style={{ color: "var(--primary)", fontWeight: 600 }}>{branchName}</span> branch and trace the automatic triggers.
              </p>

              {/* Progress Flow Blocks */}
              <div style={{ display: "flex", flexDirection: "column", gap: "0.75rem" }}>
                <div style={{
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "space-between",
                  padding: "0.75rem 1rem",
                  borderRadius: "8px",
                  background: deployStep >= 1 ? "rgba(var(--primary-rgb), 0.1)" : "rgba(255,255,255,0.02)",
                  border: deployStep >= 1 ? "1px solid rgba(var(--primary-rgb), 0.3)" : "1px solid rgba(255,255,255,0.04)"
                }}>
                  <span style={{ fontSize: "0.875rem", fontWeight: 500 }}>1. Local git commit & push to GitHub</span>
                  <span style={{ color: deployStep >= 1 ? "var(--primary)" : "var(--text-muted)", fontSize: "0.75rem", fontWeight: 600 }}>
                    {deployStep >= 1 ? "✓ TRIGGERED" : "PENDING"}
                  </span>
                </div>

                <div style={{
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "space-between",
                  padding: "0.75rem 1rem",
                  borderRadius: "8px",
                  background: deployStep >= 2 ? "rgba(var(--primary-rgb), 0.1)" : "rgba(255,255,255,0.02)",
                  border: deployStep >= 2 ? "1px solid rgba(var(--primary-rgb), 0.3)" : "1px solid rgba(255,255,255,0.04)"
                }}>
                  <span style={{ fontSize: "0.875rem", fontWeight: 500 }}>2. Docker standalone build in Runner</span>
                  <span style={{ color: deployStep >= 2 ? (deployStep === 2 ? "var(--warning)" : "var(--primary)") : "var(--text-muted)", fontSize: "0.75rem", fontWeight: 600 }}>
                    {deployStep === 2 ? "BUILDING..." : deployStep > 2 ? "✓ DONE" : "PENDING"}
                  </span>
                </div>

                <div style={{
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "space-between",
                  padding: "0.75rem 1rem",
                  borderRadius: "8px",
                  background: deployStep >= 3 ? "rgba(var(--primary-rgb), 0.1)" : "rgba(255,255,255,0.02)",
                  border: deployStep >= 3 ? "1px solid rgba(var(--primary-rgb), 0.3)" : "1px solid rgba(255,255,255,0.04)"
                }}>
                  <span style={{ fontSize: "0.875rem", fontWeight: 500 }}>3. Push standalone tag to Artifact Registry</span>
                  <span style={{ color: deployStep >= 3 ? (deployStep === 3 ? "var(--warning)" : "var(--primary)") : "var(--text-muted)", fontSize: "0.75rem", fontWeight: 600 }}>
                    {deployStep === 3 ? "PUSHING..." : deployStep > 3 ? "✓ COMPLETED" : "PENDING"}
                  </span>
                </div>

                <div style={{
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "space-between",
                  padding: "0.75rem 1rem",
                  borderRadius: "8px",
                  background: deployStep >= 4 ? "rgba(var(--primary-rgb), 0.1)" : "rgba(255,255,255,0.02)",
                  border: deployStep >= 4 ? "1px solid rgba(var(--primary-rgb), 0.3)" : "1px solid rgba(255,255,255,0.04)"
                }}>
                  <span style={{ fontSize: "0.875rem", fontWeight: 500 }}>4. Hot Swap deployed Cloud Run Revision</span>
                  <span style={{ color: deployStep >= 4 ? (deployStep === 4 ? "var(--warning)" : "var(--success)") : "var(--text-muted)", fontSize: "0.75rem", fontWeight: 600 }}>
                    {deployStep === 4 ? "DEPLOYING..." : deployStep > 4 ? "✓ ACTIVE (100%)" : "PENDING"}
                  </span>
                </div>
              </div>
            </div>

            <div style={{ marginTop: "1.25rem" }}>
              <button 
                onClick={runDeploySimulation} 
                disabled={isSimulatingDeploy} 
                className="btn-primary" 
                style={{ width: "100%", background: "linear-gradient(135deg, var(--secondary), var(--primary))" }}
              >
                {isSimulatingDeploy ? "Running Pipeline..." : "Simulate Pipeline Trigger"}
              </button>
            </div>
          </div>
        </section>
      </main>

      {/* Sleek Footer */}
      <footer style={{
        borderTop: "1px solid var(--border-color)",
        padding: "1.5rem 0",
        background: "rgba(3, 7, 18, 0.4)",
        backdropFilter: "blur(5px)",
        width: "100%",
        zIndex: 2
      }}>
        <div className="container" style={{ display: "flex", justifyContent: "space-between", alignItems: "center", flexWrap: "wrap", gap: "1rem", padding: "0 1.5rem" }}>
          <span style={{ color: "var(--text-muted)", fontSize: "0.813rem" }}>
            Designed for high performance. Powered by Google Cloud Run.
          </span>
          <div style={{ display: "flex", gap: "1.5rem" }}>
            <a href="https://console.cloud.google.com" target="_blank" rel="noreferrer" className="btn-outline" style={{ padding: "0.375rem 0.75rem", fontSize: "0.75rem", display: "flex", alignItems: "center", gap: "0.35rem" }}>
              GCP Console <ExternalLinkIcon />
            </a>
            <a href="https://github.com" target="_blank" rel="noreferrer" className="btn-outline" style={{ padding: "0.375rem 0.75rem", fontSize: "0.75rem", display: "flex", alignItems: "center", gap: "0.35rem" }}>
              GitHub Repo <ExternalLinkIcon />
            </a>
          </div>
        </div>
      </footer>
    </div>
  );
}
