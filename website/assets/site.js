const picker = document.querySelector("#pick-grid");
const target = document.querySelector("#target-grid");
const status = document.querySelector("#status");
const demo = document.querySelector(".demo");
const example = document.querySelector("#demo-example");
if (picker && target && status && demo && example) {
  const positions = [
    "top-left",
    "top-center",
    "top-right",
    "middle-left",
    "center",
    "middle-right",
    "bottom-left",
    "bottom-center",
    "bottom-right",
  ];
  positions.forEach((position, index) => {
    const button = document.createElement("button");
    button.type = "button";
    button.setAttribute("aria-label", `Choose ${position} cell`);
    button.setAttribute("aria-pressed", "false");
    const board = document.createElement("div");
    board.setAttribute("aria-hidden", "true");
    button.addEventListener("click", () => {
      picker.querySelectorAll("button").forEach((item) => {
        item.setAttribute("aria-pressed", "false");
        item.textContent = "";
      });
      target.querySelectorAll("div").forEach((item) => {
        item.classList.remove("active");
        item.textContent = "";
      });
      button.setAttribute("aria-pressed", "true");
      button.textContent = "X";
      board.classList.add("active");
      board.textContent = "↓";
      status.textContent = `You chose the ${position} cell. Your opponent goes to the ${position} board.`;
    });
    picker.append(button);
    target.append(board);
  });
  status.textContent = "Choose a cell to see the next board.";
  status.hidden = false;
  demo.hidden = false;
  example.hidden = true;
}
