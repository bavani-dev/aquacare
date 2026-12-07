import {
  createUserWithEmailAndPassword,
  signInWithEmailAndPassword,
  signOut,
  onAuthStateChanged,
} from "firebase/auth";

import { auth, db } from "../firebase";
import { doc, setDoc, serverTimestamp } from "firebase/firestore";

// Register customer
export const registerUser = async (name, email, password) => {
  const result = await createUserWithEmailAndPassword(auth, email, password);

  await setDoc(doc(db, "users", result.user.uid), {
    uid: result.user.uid,
    name,
    email,
    role: "customer",
    createdAt: serverTimestamp(),
  });

  return result.user;
};

// Login user
export const loginUser = async (email, password) => {
  const result = await signInWithEmailAndPassword(auth, email, password);

  return result.user;
};

// Logout user
export const logoutUser = async () => {
  await signOut(auth);
};

// Monitor authentication state
export const observeAuth = (callback) => {
  return onAuthStateChanged(auth, callback);
};
