export function toggleSection(

  activeSection: string | null,

  id: string,

): string | null {

  return activeSection === id ? null : id;

}

export function selectProperty(

  id: string | null,

) {

  return id;

}
