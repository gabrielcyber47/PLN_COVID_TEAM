import type { Metadata } from "next";
import { DemographicsView } from "./DemographicsView";

export const metadata: Metadata = {
  title: "Dados demográficos (Censo 2022) | Mineração de Texto e PLN | Unilins",
  description:
    "População residente do Brasil, das Grandes Regiões e das UFs por sexo e idade, segundo o Censo Demográfico 2022 do IBGE, com fontes, definições e limitações.",
};

export default function DadosDemograficosPage() {
  return <DemographicsView />;
}
