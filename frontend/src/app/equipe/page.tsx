import { permanentRedirect } from "next/navigation";

// A antiga página "Equipe" foi substituída pela página "Desenvolvedores".
// Mantida apenas como redirecionamento para não quebrar links antigos.
export default function EquipePage() {
  permanentRedirect("/desenvolvedores");
}
