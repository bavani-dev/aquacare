import { initializeApp } from "firebase/app";
import { getAuth } from "firebase/auth";
import { getFirestore } from "firebase/firestore";

const firebaseConfig = {
  apiKey: "AIzaSyCWOWLTy-cZSHHv8X4HGwF6INq2cKp8QkY",
  authDomain: "aquacare-70740.firebaseapp.com",
  projectId: "aquacare-70740",
  storageBucket: "aquacare-70740.firebasestorage.app",
  messagingSenderId: "1017304015644",
  appId: "1:1017304015644:web:51afa38c49ab98188e10d9",
  measurementId: "G-J1GZB2YMZC",
};

const app = initializeApp(firebaseConfig);

export const auth = getAuth(app);
export const db = getFirestore(app);

export default app;
