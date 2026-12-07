
import { useState } from "react";
import { loginUser, logoutUser } from "./services/authService";

export default function AdminLogin() {
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(false);

  const handleLogin = async (e) => {
    e.preventDefault();
    setError("");
    setLoading(true);

    try {
      const user = await loginUser(email, password);
      const adminUID = import.meta.env.VITE_ADMIN_UID;

      if (!adminUID || user.uid !== adminUID) {
        await logoutUser();
        throw new Error("Access denied. Admin account only.");
      }
    } catch (err) {
      setError(err.message || "Login failed. Please try again.");
    } finally {
      setLoading(false);
    }
  };

  return (
    <div style={{
      minHeight: "100vh",
      display: "grid",
      placeItems: "center",
      background: "#f1f5f9",
      fontFamily: "Arial, sans-serif"
    }}>
      <form
        onSubmit={handleLogin}
        style={{
          width: "min(360px, 85%)",
          padding: "32px",
          background: "white",
          borderRadius: "14px",
          boxShadow: "0 8px 30px rgba(0,0,0,0.08)"
        }}
      >
        <h2 style={{ color: "#0f766e" }}>AquaCare Admin</h2>
        <p style={{ color: "#64748b" }}>
          Sign in to manage AquaCare
        </p>

        <label>Email address</label>
        <input
          type="email"
          value={email}
          onChange={(e) => setEmail(e.target.value)}
          required
          style={inputStyle}
          placeholder="Admin email"
        />

        <label>Password</label>
        <input
          type="password"
          value={password}
          onChange={(e) => setPassword(e.target.value)}
          required
          style={inputStyle}
          placeholder="Password"
        />

        {error && (
          <p style={{ color: "red", fontSize: "14px" }}>
            {error}
          </p>
        )}

        <button
          type="submit"
          disabled={loading}
          style={{
            width: "100%",
            padding: "12px",
            marginTop: "18px",
            background: "#0f766e",
            color: "white",
            border: "none",
            borderRadius: "7px",
            cursor: "pointer"
          }}
        >
          {loading ? "Signing in..." : "Sign In"}
        </button>
      </form>
    </div>
  );
}

const inputStyle = {
  width: "100%",
  boxSizing: "border-box",
  padding: "12px",
  margin: "8px 0 18px",
  border: "1px solid #cbd5e1",
  borderRadius: "7px"
};
