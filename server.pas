// BotWar v2 - сервер
//==================================USES==================================
uses System, System.IO, System.Net, System.Net.Sockets, System.Diagnostics, GraphWPF, Controls;
//==================================CONSTS================================
const
  TurnTimeoutMs = 2000;
  GameCount = 4;
  col1w = 0.1;
  col2w = 0.6;
  col3w = 0.7;
  col4w = 0.8;
  col5w = 0.9;
  col6w = 1;
//==================================TYPES=================================
type
  Tplayer = class
    Client: TcpClient;
    Reader: StreamReader;
    Writer: StreamWriter;
    Name: string;
    Wins,Draws,Looses,Points: integer;
  end;
  TGame = class
    Field: array[,] of integer;
    Player1, Player2: integer;
    Winner, Game: integer;
    GameTime: string;
    Duration: real;
  end;
//==================================VARS==================================
var
  N : integer = 10;
  wincount : integer = 5;
  board: array[,] of integer;
  FigTurn, BotCount: integer;
  Players: array of Tplayer;
  listener: TCPlistener;
  Wins1, Wins2, Draws: integer;
  TournamentStarted: boolean;
  ActivePlayers: array[1..2] of integer;
  order : array of integer;
  LastWinner, LastGame: integer;
  LastGameTime: string;
  LastGameDuration: real;
  LastWinFig: string;
  History: array of TGame;
  HistoryCount: integer;
  HistoryIndex: integer;
  TournamentFinished: boolean;
//===============================FUNCTIONS================================
procedure DrawGrid();
begin
  pen.Width:=3;
  line(0,window.Height * 0.1,window.Width,window.Height * 0.1);
  line(0,window.Height * 0.15,window.Width,window.Height * 0.15);
  for var i := 1 to BotCount-1 do
    line(0,window.Height * (0.15+(0.45 / BotCount)*i),window.Width,window.Height * (0.15+0.45 / BotCount*i));
  line(0,window.Height * 0.6,window.Width,window.Height * 0.6);
  
  line(window.Width*col1w,window.Height*0.1,window.Width*col1w,window.Height*0.6);
  line(window.Width*col2w,window.Height*0.1,window.Width*col2w,window.Height*0.6);
  line(window.Width*col3w,window.Height*0.1,window.Width*col3w,window.Height*0.6);
  line(window.Width*col4w,window.Height*0.1,window.Width*col4w,window.Height*0.6);
  line(window.Width*col5w,window.Height*0.1,window.Width*col5w,window.Height*0.6);
end;
procedure DrawStats();
begin
  font.Size := 80;
  font.Color:= color.FromRgb(16,44,56);
  Drawtext(0,0,window.Width,window.Height*0.1,'BOTWAR');
  font.Size:=20;
  font.color:=colors.Black;
  Drawtext(0,window.Height * 0.1,window.Width*col1w,window.Height * 0.05,'Номер');
  Drawtext(window.Width*col1w,window.Height * 0.1,window.Width*(col2w-col1w),window.Height * 0.05,'Название');
  Drawtext(window.Width*col2w,window.Height * 0.1,window.Width*(col3w-col2w),window.Height * 0.05,'Победы');
  Drawtext(window.Width*col3w,window.Height * 0.1,window.Width*(col4w-col3w),window.Height * 0.05,'Поражения');
  Drawtext(window.Width*col4w,window.Height * 0.1,window.Width*(col5w-col4w),window.Height * 0.05,'Ничьи');
  Drawtext(window.Width*col5w,window.Height * 0.1,window.Width*(col6w-col5w),window.Height * 0.05,'Очки');
  for var i := 1 to BotCount do
  begin
    DrawText(0, Window.Height*(0.15+0.45*(i-1)/BotCount), Window.Width*col1w, Window.Height*0.45/BotCount, i.ToString);
    DrawText(Window.Width*col1w, Window.Height*(0.15+0.45*(i-1)/BotCount), Window.Width*(col2w-col1w), Window.Height*0.45/BotCount, Players[order[i-1]].Name);
    DrawText(Window.Width*col2w, Window.Height*(0.15+0.45*(i-1)/BotCount), Window.Width*(col3w-col2w), Window.Height*0.45/BotCount, Players[order[i-1]].Wins.ToString);
    DrawText(Window.Width*col3w, Window.Height*(0.15+0.45*(i-1)/BotCount), Window.Width*(col4w-col3w), Window.Height*0.45/BotCount, Players[order[i-1]].Looses.ToString);
    DrawText(Window.Width*col4w, Window.Height*(0.15+0.45*(i-1)/BotCount), Window.Width*(col5w-col4w), Window.Height*0.45/BotCount, Players[order[i-1]].Draws.ToString);
    DrawText(Window.Width*col5w, Window.Height*(0.15+0.45*(i-1)/BotCount), Window.Width*(col6w-col5w), Window.Height*0.45/BotCount, Players[order[i-1]].Points.ToString);
  end;
    
end;
procedure DrawStatus(text:string);
begin
  
end;

procedure DrawField();
begin
  var fieldX := Window.Width * 0.03;
  var fieldY := Window.Height * 0.63;
  var fieldSize := Min(Window.Width * 0.4, Window.Height * 0.34);
  var cellSize := fieldSize / N;
  for var i := 0 to N do
  begin
    Line(fieldX+i*cellSize, fieldY, fieldX+i*cellSize, fieldY+fieldSize);
    Line(fieldX, fieldY+i*cellSize, fieldX+fieldSize, fieldY+i*cellSize);
  end;
  Pen.Width := 2;
  for var i := 0 to N-1 do
    for var j := 0 to N-1 do
    begin
      var x := fieldX + (j+0.5)*cellSize;
      var y := fieldY + (i+0.5)*cellSize;
      var r := cellSize*0.3;
  
      if board[i,j] = 1 then
      begin
        pen.Color := colors.Red;
        Line(x-r, y-r, x+r, y+r);
        Line(x-r, y+r, x+r, y-r);
        pen.Color := colors.Black;
      end
      else if board[i,j] = 2 then
      begin
        pen.Color := colors.Blue;
        DrawCircle(x,y,r);
        pen.Color := colors.Black;
      end;

    end;
  Pen.Width := 1;
end;
procedure DrawGameInfo();
begin
  var winnerName: string;
  if LastWinner = 0 then
    winnerName := 'Ничья'
  else if LastWinner = -1 then
    winnerName := 'Ошибка'
  else
  begin
    winnerName := Players[ActivePlayers[LastWinner]].Name;
    if LastWinner = 1 then lastwinfig := 'X'
    else lastwinfig := 'O';
  end;


  Font.Size := 24;
  DrawText(Window.Width*0.45, Window.Height*0.6, Window.Width*0.55, Window.Height*0.06, 'Игра ' + (HistoryIndex+1).ToString + ' / ' + HistoryCount.ToString);

  Font.Size := 18;
  DrawText(window.Width*0.45, Window.Height*0.66, Window.Width*0.55, Window.Height*0.05, Players[ActivePlayers[1]].Name + ' VS ' + Players[ActivePlayers[2]].Name);
  DrawText(Window.Width*0.45, Window.Height*0.71, Window.Width*0.55, Window.Height*0.05, 'Победитель: ' + winnerName + '(' + lastWinFig + ')');
  DrawText(Window.Width*0.45, Window.Height*0.76, Window.Width*0.55, Window.Height*0.05, 'Партия: ' + LastGame.ToString + '/' + GameCount.ToString);
  DrawText(Window.Width*0.45, Window.Height*0.81, Window.Width*0.55, Window.Height*0.05, 'Время: ' + LastGameTime);
  DrawText(Window.Width*0.45, Window.Height*0.86, Window.Width*0.55, Window.Height*0.05, 'Длительность вычислений: ' + round(lastgameDuration).Tostring + 'мс');
end;

procedure DrawAll();
begin
  Window.Maximize();
  Window.Clear();
  order := Range(1, BotCount) //возвращает последовательность с 1 по botcount вклбчительно все
  .OrderByDescending(i -> Players[i].Points) // сортирует по убыванию (в скобках указывается лямбда-выражение(->), это скоращенная функция, то есть она по сути говорит что сравнивай по points
  .ThenByDescending(i -> Players[i].Wins).ToArray; //если одинаково по первой сортировке, то сорттируем по wins  и toarray делает из последовательности массивчик
  drawGrid();
  drawStats();
end;

procedure ShowGame(i: integer);
begin
  if (i < 0) or (i >= HistoryCount) then
    exit;

  var g := History[i];
  HistoryIndex := i;
  
  board := g.Field;
  ActivePlayers[1] := g.Player1;
  ActivePlayers[2] := g.Player2;
  LastWinner := g.Winner;
  LastGame := g.Game;
  LastGameTime := g.GameTime;
  LastGameDuration := g.Duration;
  LastWinFig := '';
  
  DrawAll();
  DrawField();
  DrawGameInfo();
end;

procedure KeyDown(k : key);
begin
  if (k = key.Enter) and (BotCount >= 2) then
    TournamentStarted:=true;
  if TournamentFinished then
  begin
    if k = Key.Left then
      ShowGame(HistoryIndex-1);
  
    if k = Key.Right then
      ShowGame(HistoryIndex+1);
  end;
end;

procedure SaveGame();
begin
  var g :=  new TGame;

  g.Field := board;
  g.Player1 := ActivePlayers[1];
  g.Player2 := ActivePlayers[2];
  g.Winner := LastWinner;
  g.Game := LastGame;
  g.GameTime := LastGameTime;
  g.Duration := LastGameDuration;

  History[HistoryCount] := g;
  HistoryCount += 1;
end;

procedure StartServer();
begin
  listener := new TcpListener(IPAddress.Any, 6767);
  listener.Start();
  Writeln('ждем игркоов...');
  while not tournamentStarted do
  begin
    if listener.Pending() then 
    begin
      BotCount+=1;
      SetLength(Players, BotCount+1);
      players[BotCount] := new Tplayer;
      players[BotCount].client := listener.AcceptTcpClient();
      var net := players[BotCount].Client.GetStream;
      players[BotCount].reader := new streamreader(net);
      players[BotCount].writer := new streamwriter(net);
      Players[BotCount].name := Players[BotCount].reader.ReadLine();
      Writeln(Players[BotCount].name, ' подключён!');
      drawall();
    end;
    sleep(50);
  end;
end;

procedure SendState(id: integer;curtype: string);
begin
  var writer := players[id].Writer;
  writer.writeline(curtype);
  if ActivePlayers[FigTurn] = id then writer.writeline(True)
  else writer.writeline(False);
  writer.WriteLine(N);
  writer.WriteLine(Wincount);
  if id = ActivePlayers[1] then writer.WriteLine(1)
  else if id = ActivePlayers[2] then writer.WriteLine(2)
  else writer.WriteLine(0);
  for var i:=0 to N-1 do
    for var j := 0 to N-1 do
      writer.writeline(board[i,j]);
  writer.Flush;
end;

function CheckDraw(): boolean;
begin
  Result := true;
  for var i := 0 to N - 1 do
    for var j := 0 to N - 1 do
      if board[i, j] = 0 then
      begin
        Result := false;
        exit;
      end;
end;

procedure SwitchTurn();
begin
  if FigTurn = 1 then FigTurn := 2
  else FigTurn := 1;
end;

function ValidMove(row, col: integer): boolean;
begin
  Result := false;
  if (row >= 0) and (row < N) and (col >= 0) and (col < N) then
    Result := board[row, col] = 0;
end;

function ApplyMove(row, col: integer): boolean;
begin
  Result := ValidMove(row, col);
  if Result then
    board[row, col] := FigTurn;
end;

function CheckWin(col, row, fig, win: integer): boolean;
var
  count: integer;
begin
  Result := false;
  count := 0;
  for var i := 0 to N - 1 do
  begin
    if board[i, col] = fig then
    begin
      count += 1;
      if count >= win then begin Result := true; exit; end;
    end
    else count := 0;
  end;

  count := 0;
  for var i := 0 to N - 1 do
  begin
    if board[row, i] = fig then
    begin
      count += 1;
      if count >= win then begin Result := true; exit; end;
    end
    else count := 0;
  end;

  count := 0;
  for var i := -N to N do
  begin
    var r := row + i;
    var c := col + i;
    if (r >= 0) and (r < N) and (c >= 0) and (c < N) then
    begin
      if board[r, c] = fig then
      begin
        count += 1;
        if count >= win then begin Result := true; exit; end;
      end
      else count := 0;
    end;
  end;

  count := 0;
  for var i := -N to N do
  begin
    var r := row + i;
    var c := col - i;
    if (r >= 0) and (r < N) and (c >= 0) and (c < N) then
    begin
      if board[r, c] = fig then
      begin
        count += 1;
        if count >= win then begin Result := true; exit; end;
      end
      else count := 0;
    end;
  end;
end;


function GetBotMove(id: integer; var row, col: integer): integer; //1 норм все, 0 что то не то, -1 превышено время
begin
  Result := -1;
  var timer := Stopwatch.StartNew();

  var t1 := Players[id].Reader.ReadLineAsync(); //запускает ридлн, но ассинхронно, вообще ей пофиг на все
  if not t1.Wait(TurnTimeoutMs) then exit;//ждет столько времени и если ниче так и не произошло тогда завершаем

  var remaining := TurnTimeoutMs - integer(timer.ElapsedMilliseconds);
  if remaining <= 0 then exit;

  var t2 := Players[id].Reader.ReadLineAsync();
  if not t2.Wait(remaining) then exit;

  if timer.ElapsedMilliseconds > TurnTimeoutMs then exit;

  Result := 0;
  if integer.TryParse(t1.Result, row) and integer.TryParse(t2.Result, col) then Result := 1;
end;

procedure InitGame();
begin
  FigTurn := 1;
  board := new integer[N,N];

end;

function GameLoop(): integer;
begin
  while true do
  begin
    var row, col: integer;

    SendState(ActivePlayers[1], 'state'); // отправляем поле первому боту
    SendState(ActivePlayers[2], 'state'); // и второму
    
    var status := GetBotMove(ActivePlayers[FigTurn], row, col);

    if status = -1 then
    begin
      Writeln('Превышено время хода: ',
        Players[ActivePlayers[FigTurn]].Name);
      Result := -1;
      exit;
    end;
    
    if (status = 0) or not ApplyMove(row,col) then
    begin
      SendState(ActivePlayers[1], 'game_over');
      SendState(ActivePlayers[2], 'game_over');
      Result := 3 - FigTurn;
      exit;
    end;

    if CheckWin(col,row,FigTurn,WinCount) then
    begin
      SendState(ActivePlayers[1], 'game_over');
      SendState(ActivePlayers[2], 'game_over');
      result := FigTurn;
      exit;
    end;

    if CheckDraw() then
    begin
      SendState(ActivePlayers[1], 'draw');
      SendState(ActivePlayers[2], 'draw');
      result := 0;
      exit;
    end;

    SwitchTurn();
  end;
end;
//==================================MAIN==================================
begin
  OnKeyDown := KeyDown;
  window.Maximize();
  var btnStart := Controls.Button(Window.Width*0.4,Window.Height*0.75,'Запустить',Window.Width*0.2,24);
  btnStart.Height := 50;
  btnStart.Click := () ->
  begin
    if BotCount >= 2 then
    begin
      TournamentStarted := true;
      btnstart.b.Visibility := System.Windows.visibility.Collapsed;
    end;

  end;
  StartServer();
  SetLength(History, BotCount*(BotCount-1) div 2*GameCount);
  for var i := 1 to BotCount - 1 do
    for var j := i + 1 to BotCount do
    begin
      ActivePlayers[1] := i;
      ActivePlayers[2] := j;
      Wins1 := 0;
      Wins2 := 0;
      Draws := 0;
      for var game := 1 to GameCount do
      begin
        InitGame();
        if game mod 2 = 0 then FigTurn := 2;
        var timer := Stopwatch.StartNew();
        var winner := GameLoop();
        timer.Stop();
        LastGameDuration := timer.Elapsed.TotalMilliseconds;
        LastGameTime := DateTime.Now.ToString('HH:mm:ss');
        LastWinner := winner;
        LastGame := game;
        // Победа - 3, Поражение - 0, Нчиья - 1
        if winner = -1 then
        begin
          Writeln('Ошибка. Завершение работы...');
          Exit;
        end;
        if winner = 0 then
        begin
          Players[i].Draws += 1;
          Players[j].Draws += 1;
          Players[i].Points += 1;
          Players[j].Points += 1;
          Draws += 1;
        end
        else
        begin
          var winnerId := ActivePlayers[winner];
          var loserId := ActivePlayers[3 - winner];
          Players[winnerId].Wins += 1;
          Players[winnerId].Points += 3;
          Players[loserId].Looses += 1;
          if winner = 1 then
            Wins1 += 1
          else
            Wins2 += 1;
        end;
        Writeln(Players[i].Name, ' vs ', Players[j].Name);
        Writeln('Победы: ', Wins1, ' : ', Wins2);
        Writeln('Ничьих: ', Draws);
        SaveGame();
      end;
      
    end;
  //===============================================
    for var i := 1 to BotCount do
      SendState(i, 'tournament_over');
    
    ShowGame(HistoryCount-1);
    TournamentFinished := true;
  //===============================================
end.