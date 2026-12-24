const NAMES = [
  "Mabel", "Dot", "Pip", "Henrietta", "Agnes", "Beatrice", "Clover", "Lottie", "Marigold", "Tilly",
  "Prudence", "Peggy", "Eggatha", "Yolanda", "Nugget", "Goldie", "Hennifer", "Attila", "Princess Lay-a", "Olive",
  "Biscuit", "Mildred", "Gertie", "Opal", "Ruth", "Pearl", "Winnie", "Doris", "Edna", "Flo",
  "Ginger", "Hattie", "Ida", "June", "Kiki", "Lucille", "Myrtle", "Nell", "Omelette", "Penny",
  "Queenie", "Rosie", "Sylvia", "Thelma", "Una", "Vera", "Wilma", "Yvonne", "Zelda", "Bertha",
  "Colleen", "Dolores", "Esther", "Frances", "Gladys", "Hazel", "Irma", "Joyce", "Karen", "Lorraine",
  "Maureen", "Noreen", "Pauline", "Rhoda", "Sheila", "Trudy", "Ursula", "Vivian", "Wanda", "Bernice",
  "Constance", "Deirdre", "Enid", "Fern", "Greta", "Harriet", "Imogen", "Josephine", "Kitty", "Lydia",
  "Maud", "Nora", "Odette", "Phyllis", "Ramona", "Sadie", "Tess", "Viola", "Winifred", "Barbara",
  "Cordelia", "Dorothea", "Eunice", "Fay", "Gwen", "Hilda", "Ingrid", "Judith", "Loretta", "Muriel",
  "Nadine", "Ophelia", "Patience", "Rosalind", "Selma", "Tabitha", "Verity", "Wendy", "Blanche", "Philippa",
];

/**
 * The next name on the list that nobody has. `from` is where to start looking.
 * There are more names than desks and leavers on file, so one is always free.
 */
export function nextName(from: number, taken: ReadonlySet<string>): { name: string; next: number } {
  for (let i = 0; i < NAMES.length; i++) {
    const at = (from + i) % NAMES.length;
    if (!taken.has(NAMES[at]!)) return { name: NAMES[at]!, next: at + 1 };
  }
  return { name: NAMES[from % NAMES.length]!, next: from + 1 };
}
