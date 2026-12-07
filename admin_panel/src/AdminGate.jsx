import { cloneElement, isValidElement, useEffect, useState } from "react";
import { onAuthStateChanged } from "firebase/auth";
import { auth } from "./firebase";
import { logoutUser } from "./services/authService";
import { checkAdminRole } from "./services/databaseService";
import AdminLogin from "./AdminLogin";

export default function AdminGate({ children }) {
  const [user, setUser] = useState(null);
  const [checking, setChecking] = useState(true);

  const adminUID = import.meta.env.VITE_ADMIN_UID;

  useEffect(() => {
    const unsubscribe = onAuthStateChanged(auth, async (currentUser) => {
      if (!currentUser) {
        setUser(null);
        setChecking(false);
        return;
      }

      const matchesEnvUid = adminUID && currentUser.uid === adminUID;
      const hasAdminRole = matchesEnvUid
        ? true
        : await checkAdminRole(currentUser.uid);

      if (hasAdminRole) {
        setUser(currentUser);
      } else {
        setUser(null);
        logoutUser().catch(console.error);
      }

      setChecking(false);
    });

    return unsubscribe;
  }, [adminUID]);

  if (checking) {
    return (
      <div
        style={{
          minHeight: "100vh",
          display: "grid",
          placeItems: "center",
          fontFamily: "DM Sans, sans-serif",
          color: "#17253d",
          background: "#f5f7fb",
        }}
      >
        Verifying AquaCare Admin session...
      </div>
    );
  }

  if (!user) {
    return <AdminLogin />;
  }

  if (isValidElement(children)) {
    return cloneElement(children, { adminUser: user, onLogout: logoutUser });
  }

  return children;
}
