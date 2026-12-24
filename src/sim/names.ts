const NAMES = [
  "Mabel", "Dot", "Pip", "Henrietta", "Agnes", "Beatrice", "Clover", "Lottie", "Marigold", "Tilly",
  "Prudence", "Peggy", "Eggatha", "Yolanda", "Nugget", "Goldie", "Hennifer", "Attila", "Princess Lay-a", "Olive",
  "Biscuit", "Mildred", "Gertie", "Opal", "Ruth", "Pearl", "Winnie", "Doris", "Edna", "Flo",
  "Ginger", "Hattie", "Ida", "June", "Kiki", "Lucille", "Myrtle", "Nell", "Omelette", "Penny",
  "Queenie", "Rosie", "Sylvia", "Thelma", "Una", "Vera", "Wilma", "Yvonne", "Zelda", "Bertha",
  "Colleen", "Dolores", "Esther", "Frances", "Gladys", "Hazel", "Irma", "Joyce", "Karen", "Lorraine",
];

/** Names are reused in order, with a numeral once the list runs out. */
export function nameFor(serial: number): string {
  const name = NAMES[serial % NAMES.length]!;
  const generation = Math.floor(serial / NAMES.length);
  return generation === 0 ? name : `${name} ${generation + 1}`;
}
