import Foundation

/// Every user-facing string, typed, in Portuguese (Portugal) and English.
enum L: String, CaseIterable, Sendable {
    case appName
    case tagline
    case play
    case playHint
    case modes
    case modesDetail
    case cup
    case daily
    case collection
    case records
    case settings
    case surface
    case close
    case start
    case cancel
    case ready
    case vs
    case dayStreak
    case dayStreakOne
    case dailyDoneToday
    case dailyNew
    case cupRoundNext
    case cupStart
    case capsCount
    case winsCount
    case modeQuick
    case modeQuickDetail
    case modeTwoPlayers
    case modeTwoPlayersDetail
    case modeCup
    case modeCupDetail
    case modePenalties
    case modePenaltiesDetail
    case modeClassic
    case modeClassicDetail
    case modeDaily
    case modeDailyDetail
    case modeTraining
    case modeTrainingDetail
    case rulesTitle
    case rulesQuick
    case rulesTwoPlayers
    case rulesCup
    case rulesPenalties
    case rulesClassic
    case rulesDaily
    case rulesTraining
    case dontShowAgain
    case team
    case yourTeam
    case player1
    case player2
    case you
    case rival
    case formation
    case format
    case toGoals
    case onTime
    case firstTo
    case halves
    case level
    case levelSubstitute
    case levelStarter
    case levelStar
    case surfaceGrass
    case surfaceSchoolyard
    case surfaceSchoolDesk
    case surfaceCafeTable
    case surfaceKitchenTable
    case surfaceGrassDetail
    case surfaceSchoolyardDetail
    case surfaceSchoolDeskDetail
    case surfaceCafeTableDetail
    case surfaceKitchenTableDetail
    case yourTurn
    case rivalTurn
    case turnOf
    case rivalThinking
    case goal
    case ownGoal
    case halfTime
    case goldenGoal
    case goldenGoalHint
    case penaltiesStart
    case outOfTime
    case kickoff
    case pause
    case resume
    case restart
    case leaveMatch
    case replay
    case placeKeeper
    case rivalPlacing
    case penaltyScored
    case penaltyMissed
    case classicValid
    case classicTouched
    case classicMissed
    case flicksLeft
    case challengeDone
    case challengeFailed
    case tryAgain
    case trainingGoals
    case resetPieces
    case victory
    case defeat
    case winnerIs
    case onPenalties
    case bestShot
    case speedKmh
    case flicksStat
    case newCaps
    case playAgain
    case homeScreen
    case nextRound
    case cupQuarterFinals
    case cupSemiFinals
    case cupFinal
    case cupNew
    case cupPlay
    case cupChampion
    case cupOut
    case cupPickTeam
    case cupRivalLevel
    case rarityCommon
    case rarityRare
    case rarityGolden
    case locked
    case useForTeam
    case inUse
    case teams
    case caps
    case spinHint
    case newCapTitle
    case condStarter
    case condMatches
    case condWinOne
    case condWins
    case condGoals
    case condDailyOne
    case condDaily
    case condDailyStreak
    case condWinOn
    case condBeatStar
    case condCleanSheet
    case condPenaltiesWin
    case condClassicWin
    case condCupOne
    case condCups
    case recMatches
    case recWins
    case recLosses
    case recWinRate
    case recGoalsFor
    case recGoalsAgainst
    case recBestRun
    case recCleanSheets
    case recCups
    case recDailyStreak
    case recDailyBest
    case recDailyDone
    case recTwoPlayer
    case recBestShot
    case recCaps
    case recEmpty
    case recSectionMatches
    case recSectionMore
    case setLanguage
    case setAppearance
    case appearanceSystem
    case appearanceLight
    case appearanceDark
    case setSectionLook
    case setSectionSound
    case setSectionGame
    case setSectionProgress
    case setSound
    case setVolume
    case setHaptics
    case setPrivacy
    case setAimLine
    case setSensitivity
    case sensLow
    case sensMedium
    case sensHigh
    case setTurnClock
    case setTurnClockFooter
    case setPauseSide
    case sideLeft
    case sideRight
    case setReset
    case setResetConfirm
    case setResetAction
    case setAbout
    case setVersion
    case a11yYourCap
    case a11yRivalCap
    case a11yKeeper
    case a11yBall
    case a11yFlick
    case a11yAimLeft
    case a11yAimRight
    case a11yMorePower
    case a11yLessPower
    case a11yAimValue
    case a11yScore
    case a11yKeeperLeft
    case a11yKeeperRight
    case a11yPitch
    case a11ySkipIntro
    case a11yOpenLink
    case modeLeague
    case modeLeagueDetail
    case modePuzzles
    case modePuzzlesDetail
    case rulesLeague
    case rulesPuzzles
    case threeTouches
    case threeTouchesHint
    case goAgain
    case touchOf
    case touchShort
    case leagueStart
    case leagueNew
    case leagueRound
    case leagueCardRound
    case leagueTable
    case leagueResults
    case leagueChampion
    case leagueFinished
    case leagueSeasonOver
    case leagueQuit
    case leagueQuitConfirm
    case leagueMatchLength
    case leagueNextRound
    case colTeam
    case colPlayed
    case colWon
    case colDrawn
    case colLost
    case colGoalDiff
    case colPoints
    case draw
    case puzzleName0
    case puzzleName1
    case puzzleName2
    case puzzleName3
    case puzzleName4
    case puzzleName5
    case puzzleName6
    case puzzleName7
    case puzzleName8
    case puzzleName9
    case puzzleName10
    case puzzleName11
    case puzzleStarsTotal
    case puzzleLocked
    case puzzleNext
    case puzzleStarsEarned
    case puzzleNumber
    case continueMatch
    case discardMatch
    case a11yDiscardMatch
    case condLeagueOne
    case condLeagues
    case condPuzzleStars
    case recDraws
    case recLeagues
    case recPuzzleStars

    var entry: (pt: String, en: String) {
        switch self {
        case .appName: return ("iBottleCapSoccer", "iBottleCapSoccer")
        case .tagline: return ("Futebol de caricas", "Bottle cap football")
        case .play: return ("Jogar", "Play")
        case .playHint: return ("Jogo rápido com as últimas escolhas", "Quick match with your last choices")
        case .modes: return ("Modos", "Modes")
        case .modesDetail: return ("Nove maneiras de jogar", "Nine ways to play")
        case .cup: return ("Taça do Bairro", "Neighbourhood Cup")
        case .daily: return ("Desafio do Dia", "Challenge of the Day")
        case .collection: return ("Coleção", "Collection")
        case .records: return ("Recordes", "Records")
        case .settings: return ("Definições", "Settings")
        case .surface: return ("Piso", "Surface")
        case .close: return ("Fechar", "Close")
        case .start: return ("Começar", "Start")
        case .cancel: return ("Cancelar", "Cancel")
        case .ready: return ("Pronto", "Ready")
        case .vs: return ("vs", "vs")
        case .dayStreak: return ("%d dias seguidos", "%d-day streak")
        case .dayStreakOne: return ("1 dia seguido", "1-day streak")
        case .dailyDoneToday: return ("Feito hoje", "Done today")
        case .dailyNew: return ("Novo desafio", "New challenge")
        case .cupRoundNext: return ("Próximo: %@", "Next: %@")
        case .cupStart: return ("Começa a tua taça", "Start your cup")
        case .capsCount: return ("%d de %d caricas", "%d of %d caps")
        case .winsCount: return ("%d vitórias", "%d wins")
        case .modeQuick: return ("Jogo Rápido", "Quick Match")
        case .modeQuickDetail: return ("Contra o rival da app", "Against the app's rival")
        case .modeTwoPlayers: return ("Dois Jogadores", "Two Players")
        case .modeTwoPlayersDetail: return ("No mesmo aparelho, à vez", "One device, taking turns")
        case .modeCup: return ("Taça do Bairro", "Neighbourhood Cup")
        case .modeCupDetail: return ("Oito equipas, a eliminar", "Eight teams, knockout")
        case .modePenalties: return ("Penáltis", "Penalties")
        case .modePenaltiesDetail: return ("Cinco para cada lado, depois morte súbita", "Five each, then sudden death")
        case .modeClassic: return ("Clássico (3 caricas)", "Classic (3 caps)")
        case .modeClassicDetail: return ("Sem bola: passa entre as outras duas", "No ball: pass between the other two")
        case .modeDaily: return ("Desafio do Dia", "Challenge of the Day")
        case .modeDailyDetail: return ("Uma situação nova todos os dias", "A new situation every day")
        case .modeTraining: return ("Treino", "Training")
        case .modeTrainingDetail: return ("Campo livre, sem adversário nem relógio", "A free pitch, no rival and no clock")
        case .rulesTitle: return ("Regras", "Rules")
        case .rulesQuick: return ("Toca numa das tuas caricas, puxa para trás e larga: a carica sai para o lado contrário, com a força do puxão. Com os três toques ligados, se a tua carica acertar na bola jogas outra vez, até três vezes. É golo quando a bola passa a linha entre os postes.", "Touch one of your caps, pull back and release: the cap goes the other way, as hard as you pulled. With three touches on, if your cap reaches the ball you go again, up to three times. It's a goal when the ball crosses the line between the posts.")
        case .rulesTwoPlayers: return ("Joguem à vez no mesmo aparelho. Cada jogador tem o marcador virado para o seu lado do campo. O relógio de jogada pode desligar-se nas definições.", "Take turns on the same device. Each player's scoreboard faces their own end. The turn clock can be switched off in Settings.")
        case .rulesCup: return ("Quartos de final, meias-finais e final contra equipas do bairro. O rival fica mais forte a cada ronda e o progresso fica guardado. Quem ganha leva a carica dourada.", "Quarter-finals, semi-finals and a final against neighbourhood teams. The rival gets stronger every round and your progress is kept. Win it for the golden cap.")
        case .rulesPenalties: return ("Cinco remates para cada lado, depois morte súbita. Quando defendes, arrasta o guarda-redes ao longo da linha e toca em Pronto. Quando rematas, acerta na bola com a carica.", "Five kicks each, then sudden death. When you defend, drag your keeper along the line and tap Ready. When you shoot, hit the ball with your cap.")
        case .rulesClassic: return ("Não há bola. Cada jogada tem de passar entre as tuas outras duas caricas sem tocar em nenhuma. Se conseguires, jogas outra vez; se falhares, a vez passa. A última jogada tem de entrar na baliza.", "There's no ball. Every flick has to pass between your other two caps without touching any. Make it and you go again; miss and the turn passes. The last flick has to end in the goal.")
        case .rulesDaily: return ("Marca no número de jogadas indicado. Os defensores não jogam, mas estão no caminho. É a mesma situação para toda a gente, durante o dia todo.", "Score within the flicks shown. The defenders don't play, but they're in the way. It's the same situation for everyone, all day long.")
        case .rulesTraining: return ("Remata à vontade, sem adversário nem relógio. Toca em Repor para pôr tudo no sítio.", "Flick as much as you like, with no rival and no clock. Tap Reset to put everything back.")
        case .dontShowAgain: return ("Não voltar a mostrar", "Don't show again")
        case .team: return ("Equipa", "Team")
        case .yourTeam: return ("A tua equipa", "Your team")
        case .player1: return ("Jogador 1", "Player 1")
        case .player2: return ("Jogador 2", "Player 2")
        case .you: return ("Tu", "You")
        case .rival: return ("Rival", "Rival")
        case .formation: return ("Formação", "Formation")
        case .format: return ("Formato", "Format")
        case .toGoals: return ("Aos golos", "To goals")
        case .onTime: return ("Ao tempo", "Timed")
        case .firstTo: return ("Primeiro a %d", "First to %d")
        case .halves: return ("2 partes de %d min", "2 halves of %d min")
        case .level: return ("Nível", "Level")
        case .levelSubstitute: return ("Suplente", "Substitute")
        case .levelStarter: return ("Titular", "Starter")
        case .levelStar: return ("Craque", "Star")
        case .surfaceGrass: return ("Relvado", "Grass Pitch")
        case .surfaceSchoolyard: return ("Chão do Recreio", "Schoolyard Floor")
        case .surfaceSchoolDesk: return ("Carteira da Escola", "School Desk")
        case .surfaceCafeTable: return ("Mesa do Café", "Café Table")
        case .surfaceKitchenTable: return ("Mesa da Cozinha", "Kitchen Table")
        case .surfaceGrassDetail: return ("Relva cortada às riscas. Equilibrado, bom para começar", "Striped, freshly cut grass. Balanced, good to start on")
        case .surfaceSchoolyardDetail: return ("Cimento e giz. Atrito alto, jogadas curtas", "Concrete and chalk. High friction, short plays")
        case .surfaceSchoolDeskDetail: return ("Madeira riscada. Atrito médio", "Scratched wood. Medium friction")
        case .surfaceCafeTableDetail: return ("Mármore. As caricas deslizam", "Marble. Caps glide")
        case .surfaceKitchenTableDetail: return ("Oleado aos quadrados. Ressalto vivo", "Checked oilcloth. Lively bounces")
        case .yourTurn: return ("A tua vez", "Your turn")
        case .rivalTurn: return ("Vez do rival", "Rival's turn")
        case .turnOf: return ("Vez de %@", "%@ to play")
        case .rivalThinking: return ("O rival está a pensar…", "The rival is thinking…")
        case .goal: return ("GOLO!", "GOAL!")
        case .ownGoal: return ("Autogolo", "Own goal")
        case .halfTime: return ("Intervalo", "Half-time")
        case .goldenGoal: return ("Golo de ouro", "Golden goal")
        case .goldenGoalHint: return ("Quem marcar primeiro ganha", "Next goal wins")
        case .penaltiesStart: return ("Penáltis!", "Penalties!")
        case .outOfTime: return ("Acabou o tempo", "Out of time")
        case .kickoff: return ("Pontapé de saída", "Kick-off")
        case .pause: return ("Pausa", "Pause")
        case .resume: return ("Retomar", "Resume")
        case .restart: return ("Recomeçar", "Restart")
        case .leaveMatch: return ("Sair do jogo", "Leave match")
        case .replay: return ("Repetição", "Replay")
        case .placeKeeper: return ("Arrasta o guarda-redes e toca em Pronto", "Drag your keeper, then tap Ready")
        case .rivalPlacing: return ("O rival está a posicionar o guarda-redes", "The rival is placing the keeper")
        case .penaltyScored: return ("Golo", "Scored")
        case .penaltyMissed: return ("Falhado", "Missed")
        case .classicValid: return ("Boa! Joga outra vez", "Nice! Go again")
        case .classicTouched: return ("Tocou numa carica", "Touched a cap")
        case .classicMissed: return ("Não passou entre as duas", "Missed the gap")
        case .flicksLeft: return ("Jogadas: %d", "Flicks left: %d")
        case .challengeDone: return ("Desafio cumprido!", "Challenge complete!")
        case .challengeFailed: return ("Quase! Tenta outra vez", "So close! Try again")
        case .tryAgain: return ("Tentar outra vez", "Try again")
        case .trainingGoals: return ("Golos: %d", "Goals: %d")
        case .resetPieces: return ("Repor", "Reset")
        case .victory: return ("Vitória!", "Victory!")
        case .defeat: return ("Derrota", "Defeat")
        case .winnerIs: return ("%@ ganha!", "%@ wins!")
        case .onPenalties: return ("nos penáltis (%d–%d)", "on penalties (%d–%d)")
        case .bestShot: return ("Melhor remate", "Best shot")
        case .speedKmh: return ("%d km/h", "%d km/h")
        case .flicksStat: return ("Jogadas", "Flicks")
        case .newCaps: return ("Caricas desbloqueadas", "Caps unlocked")
        case .playAgain: return ("Jogar outra vez", "Play again")
        case .homeScreen: return ("Início", "Home")
        case .nextRound: return ("Próxima ronda", "Next round")
        case .cupQuarterFinals: return ("Quartos de final", "Quarter-finals")
        case .cupSemiFinals: return ("Meias-finais", "Semi-finals")
        case .cupFinal: return ("Final", "Final")
        case .cupNew: return ("Nova taça", "New cup")
        case .cupPlay: return ("Jogar contra %@", "Play %@")
        case .cupChampion: return ("Campeões do bairro!", "Neighbourhood champions!")
        case .cupOut: return ("Ficaste pelo caminho", "Knocked out")
        case .cupPickTeam: return ("Escolhe a tua equipa", "Pick your team")
        case .cupRivalLevel: return ("Rival: %@", "Rival: %@")
        case .rarityCommon: return ("Comum", "Common")
        case .rarityRare: return ("Rara", "Rare")
        case .rarityGolden: return ("Dourada", "Golden")
        case .locked: return ("Bloqueada", "Locked")
        case .useForTeam: return ("Usar na minha equipa", "Use for my team")
        case .inUse: return ("Em uso", "In use")
        case .teams: return ("Equipas", "Teams")
        case .caps: return ("Caricas", "Caps")
        case .spinHint: return ("Arrasta para rodar", "Drag to spin")
        case .newCapTitle: return ("Nova carica!", "New cap!")
        case .condStarter: return ("Disponível desde o início", "Available from the start")
        case .condMatches: return ("Joga %d jogos", "Play %d matches")
        case .condWinOne: return ("Ganha um jogo", "Win a match")
        case .condWins: return ("Ganha %d jogos", "Win %d matches")
        case .condGoals: return ("Marca %d golos", "Score %d goals")
        case .condDailyOne: return ("Cumpre um Desafio do Dia", "Complete a Challenge of the Day")
        case .condDaily: return ("Cumpre %d Desafios do Dia", "Complete %d daily challenges")
        case .condDailyStreak: return ("Chega a %d dias seguidos no Desafio do Dia", "Reach a %d-day daily challenge streak")
        case .condWinOn: return ("Ganha um jogo no piso «%@»", "Win a match on the %@")
        case .condBeatStar: return ("Ganha a um rival Craque", "Beat a Star rival")
        case .condCleanSheet: return ("Ganha sem sofrer golos", "Win without conceding")
        case .condPenaltiesWin: return ("Ganha um jogo de Penáltis", "Win a Penalties match")
        case .condClassicWin: return ("Ganha um jogo Clássico", "Win a Classic match")
        case .condCupOne: return ("Ganha a Taça do Bairro", "Win the Neighbourhood Cup")
        case .condCups: return ("Ganha a Taça do Bairro %d vezes", "Win the Neighbourhood Cup %d times")
        case .recMatches: return ("Jogos", "Matches")
        case .recWins: return ("Vitórias", "Wins")
        case .recLosses: return ("Derrotas", "Losses")
        case .recWinRate: return ("Vitórias (%)", "Win rate")
        case .recGoalsFor: return ("Golos marcados", "Goals scored")
        case .recGoalsAgainst: return ("Golos sofridos", "Goals conceded")
        case .recBestRun: return ("Melhor sequência de vitórias", "Best winning run")
        case .recCleanSheets: return ("Jogos sem sofrer golos", "Clean sheets")
        case .recCups: return ("Taças ganhas", "Cups won")
        case .recDailyStreak: return ("Sequência no desafio", "Daily streak")
        case .recDailyBest: return ("Melhor sequência no desafio", "Best daily streak")
        case .recDailyDone: return ("Desafios cumpridos", "Challenges completed")
        case .recTwoPlayer: return ("Jogos a dois", "Two-player matches")
        case .recBestShot: return ("Melhor remate", "Best shot")
        case .recCaps: return ("Caricas colecionadas", "Caps collected")
        case .recEmpty: return ("Ainda não há jogos. Vamos a isso?", "No matches yet. Shall we?")
        case .recSectionMatches: return ("Contra o rival", "Against the rival")
        case .recSectionMore: return ("Mais", "More")
        case .setLanguage: return ("Idioma", "Language")
        case .setAppearance: return ("Aspeto", "Appearance")
        case .appearanceSystem: return ("Sistema", "System")
        case .appearanceLight: return ("Claro", "Light")
        case .appearanceDark: return ("Escuro", "Dark")
        case .setSectionLook: return ("Idioma e aspeto", "Language and appearance")
        case .setSectionSound: return ("Som e háptica", "Sound and haptics")
        case .setSectionGame: return ("Jogo", "Gameplay")
        case .setSectionProgress: return ("Progresso", "Progress")
        case .setSound: return ("Som", "Sound")
        case .setVolume: return ("Volume", "Volume")
        case .setHaptics: return ("Háptica", "Haptics")
        case .setPrivacy: return ("Política de privacidade", "Privacy policy")
        case .setAimLine: return ("Linha de mira", "Aim line")
        case .setSensitivity: return ("Sensibilidade do puxão", "Pull sensitivity")
        case .sensLow: return ("Baixa", "Low")
        case .sensMedium: return ("Média", "Medium")
        case .sensHigh: return ("Alta", "High")
        case .setTurnClock: return ("Relógio de jogada", "Turn clock")
        case .setTurnClockFooter: return ("15 segundos por jogada. Desligado, o jogo a dois não tem pressa; contra o rival o relógio fica sempre ligado.", "15 seconds per turn. Switched off, two-player games have no rush; against the rival the clock always runs.")
        case .setPauseSide: return ("Botão de pausa", "Pause button")
        case .sideLeft: return ("Esquerda", "Left")
        case .sideRight: return ("Direita", "Right")
        case .setReset: return ("Repor progresso", "Reset progress")
        case .setResetConfirm: return ("Apagar coleção, recordes, taça e desafio? Não dá para desfazer.", "Erase collection, records, cup and challenge? This can't be undone.")
        case .setResetAction: return ("Apagar tudo", "Erase everything")
        case .setAbout: return ("Sobre", "About")
        case .setVersion: return ("Versão", "Version")
        case .a11yYourCap: return ("A tua carica %d", "Your cap %d")
        case .a11yRivalCap: return ("Carica do rival %d", "Rival cap %d")
        case .a11yKeeper: return ("guarda-redes", "keeper")
        case .a11yBall: return ("Bola", "Ball")
        case .a11yFlick: return ("Rematar", "Flick")
        case .a11yAimLeft: return ("Apontar mais à esquerda", "Aim further left")
        case .a11yAimRight: return ("Apontar mais à direita", "Aim further right")
        case .a11yMorePower: return ("Mais força", "More power")
        case .a11yLessPower: return ("Menos força", "Less power")
        case .a11yAimValue: return ("Direção %d graus, força %d por cento", "Direction %d degrees, power %d percent")
        case .a11yScore: return ("%@ %d, %@ %d", "%@ %d, %@ %d")
        case .a11yKeeperLeft: return ("Guarda-redes para a esquerda", "Keeper to the left")
        case .a11yKeeperRight: return ("Guarda-redes para a direita", "Keeper to the right")
        case .a11yPitch: return ("Campo de jogo", "Pitch")
        case .a11ySkipIntro: return ("Saltar apresentação", "Skip intro")
        case .a11yOpenLink: return ("Abre no Safari", "Opens in Safari")
        case .modeLeague: return ("Liga do Bairro", "Neighbourhood League")
        case .modeLeagueDetail: return ("Oito equipas, catorze jornadas", "Eight teams, fourteen rounds")
        case .modePuzzles: return ("Desafios", "Challenges")
        case .modePuzzlesDetail: return ("Doze situações, até três estrelas", "Twelve situations, up to three stars")
        case .rulesLeague: return ("Todas as equipas jogam duas vezes contra todas: catorze jornadas. A vitória vale 3 pontos e o empate 1. Os jogos são a tempo e podem acabar empatados. O resto da jornada joga-se sozinho e a classificação fica guardada.", "Every team plays every other twice: fourteen rounds. A win is worth 3 points and a draw 1. Matches are timed and can end level. The rest of the round plays itself and the table is kept.")
        case .rulesPuzzles: return ("Marca em três jogadas, no máximo. Uma jogada vale três estrelas, duas valem duas e três valem uma. Os defensores não jogam, mas estão no caminho. Cada desafio superado abre o seguinte.", "Score in three flicks at most. One flick is worth three stars, two is worth two and three is worth one. The defenders don't play, but they're in the way. Each challenge you clear opens the next.")
        case .threeTouches: return ("Três toques", "Three touches")
        case .threeTouchesHint: return ("Se a tua carica acerta na bola, jogas outra vez, até três", "If your cap reaches the ball, you go again, up to three")
        case .goAgain: return ("Outra vez!", "Go again!")
        case .touchOf: return ("Toque %d de 3", "Touch %d of 3")
        case .touchShort: return ("Toque %d/3", "Touch %d/3")
        case .leagueStart: return ("Começa a tua época", "Start your season")
        case .leagueNew: return ("Nova época", "New season")
        case .leagueRound: return ("Jornada %d de %d", "Round %d of %d")
        case .leagueCardRound: return ("Jornada %d · %dº lugar", "Round %d · position %d")
        case .leagueTable: return ("Classificação", "Table")
        case .leagueResults: return ("Resultados da jornada %d", "Round %d results")
        case .leagueChampion: return ("Campeões da Liga!", "League champions!")
        case .leagueFinished: return ("Acabaste em %dº lugar", "You finished in position %d")
        case .leagueSeasonOver: return ("Época terminada", "Season over")
        case .leagueQuit: return ("Desistir da época", "Abandon season")
        case .leagueQuitConfirm: return ("A classificação desta época perde-se.", "This season's table will be lost.")
        case .leagueMatchLength: return ("Duração dos jogos", "Match length")
        case .leagueNextRound: return ("Próxima jornada", "Next round")
        case .colTeam: return ("Equipa", "Team")
        case .colPlayed: return ("J", "P")
        case .colWon: return ("V", "W")
        case .colDrawn: return ("E", "D")
        case .colLost: return ("D", "L")
        case .colGoalDiff: return ("DG", "GD")
        case .colPoints: return ("P", "Pts")
        case .draw: return ("Empate", "Draw")
        case .puzzleName0: return ("Primeiro remate", "First shot")
        case .puzzleName1: return ("Pela esquerda", "Down the left")
        case .puzzleName2: return ("Entre dois", "Between two")
        case .puzzleName3: return ("A barreira", "The wall")
        case .puzzleName4: return ("De longe", "From range")
        case .puzzleName5: return ("Contornar", "Around them")
        case .puzzleName6: return ("Junto à linha", "Along the line")
        case .puzzleName7: return ("Ao poste", "Off the post")
        case .puzzleName8: return ("Área cheia", "Crowded box")
        case .puzzleName9: return ("Do canto", "From the corner")
        case .puzzleName10: return ("Bater o guarda-redes", "Beat the keeper")
        case .puzzleName11: return ("A grande final", "The big final")
        case .puzzleStarsTotal: return ("%d de %d estrelas", "%d of %d stars")
        case .puzzleLocked: return ("Supera o anterior para abrir", "Clear the previous one to open")
        case .puzzleNext: return ("Próximo desafio", "Next challenge")
        case .puzzleStarsEarned: return ("%d de 3 estrelas", "%d of 3 stars")
        case .puzzleNumber: return ("Desafio %d", "Challenge %d")
        case .continueMatch: return ("Continuar partida", "Continue match")
        case .discardMatch: return ("Descartar", "Discard")
        case .a11yDiscardMatch: return ("Descartar o jogo guardado", "Discard the saved match")
        case .condLeagueOne: return ("Ganha a Liga do Bairro", "Win the Neighbourhood League")
        case .condLeagues: return ("Ganha a Liga do Bairro %d vezes", "Win the Neighbourhood League %d times")
        case .condPuzzleStars: return ("Junta %d estrelas nos Desafios", "Collect %d stars in Challenges")
        case .recDraws: return ("Empates", "Draws")
        case .recLeagues: return ("Ligas ganhas", "Leagues won")
        case .recPuzzleStars: return ("Estrelas nos desafios", "Challenge stars")
        }
    }
}
