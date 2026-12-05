// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get dashboardMonthlySummary => 'Resumo Mensal';

  @override
  String get dashboardIncomes => 'Receitas';

  @override
  String get dashboardUpcomingDues => 'Próximos Vencimentos';

  @override
  String get dashboardNoUpcomingDues => 'Nada vence nos próximos 10 dias';

  @override
  String get dashboardDueToday => 'Hoje';

  @override
  String get dashboardDueTomorrow => 'Amanhã';

  @override
  String dashboardDueInDays(int days) {
    return 'Em $days dias';
  }

  @override
  String get dashboardCategorySpending => 'Gastos por Categoria';

  @override
  String get defaultTransaction => 'Transação';

  @override
  String get loginSubtitle => 'O seu curador digital financeiro.';

  @override
  String get loginEmailLabel => 'E-mail';

  @override
  String get loginPasswordLabel => 'Senha';

  @override
  String get loginSubmitButton => 'Entrar';

  @override
  String get loginGoogleButton => 'Continuar com o Google';

  @override
  String get loginNoAccount => 'Não tem uma conta? ';

  @override
  String get loginCreateNow => 'Criar agora';

  @override
  String get loginErrorFallback => 'Ocorreu um erro ao fazer login.';

  @override
  String get authErrorInvalidCredentials => 'E-mail ou senha incorretos.';

  @override
  String get authErrorEmailAlreadyInUse => 'Este e-mail já está em uso.';

  @override
  String get authErrorWeakPassword => 'A senha fornecida é muito fraca.';

  @override
  String get authErrorUserDisabled => 'Esta conta de usuário foi desativada.';

  @override
  String get authErrorCancelled => 'A autenticação foi cancelada.';

  @override
  String get authErrorUserNotFound => 'Conta de usuário não encontrada.';

  @override
  String get signupTitle => 'Crie sua conta';

  @override
  String get signupSubtitle => 'Comece a organizar suas finanças hoje.';

  @override
  String get signupNameLabel => 'Nome';

  @override
  String get signupNameHint => 'Digite seu nome';

  @override
  String get signupSubmitButton => 'Criar conta';

  @override
  String get signupErrorFallback => 'Ocorreu um erro ao criar conta.';

  @override
  String get navHome => 'Home';

  @override
  String get navAdd => 'Adicionar';

  @override
  String get navTrans => 'Transações';

  @override
  String get accountsTitle => 'Minhas Contas';

  @override
  String get accountsComingSoon => 'Funcionalidade disponível em breve!';

  @override
  String get accountsEmpty => 'Nenhuma conta adicionada. Comece criando uma!';

  @override
  String get accountsBanks => 'Bancos & Carteiras';

  @override
  String get accountsAddAccount => 'Nova Conta';

  @override
  String get accountsEditAccount => 'Editar Conta';

  @override
  String get accountsNameLabel => 'NOME';

  @override
  String get accountsNameHint => 'Nome da conta';

  @override
  String get accountsCategoryLabel => 'CATEGORIA';

  @override
  String get accountsSaveAccount => 'Salvar Conta';

  @override
  String get accountsDeleteAccount => 'Deletar Conta';

  @override
  String get accountsConfirmDelete =>
      'Tem certeza que deseja deletar esta conta?';

  @override
  String get accountsDeleted => '(Deletada)';

  @override
  String get accountsDueDateLabel => 'VENCIMENTO (FATURA/CARTÃO)';

  @override
  String get accountsCategoryCreditCard => 'Cartão de Crédito';

  @override
  String get accountsErrorNotFound => 'Conta não encontrada.';

  @override
  String get accountsErrorNotAuthenticated =>
      'Usuário não autenticado. Por favor, faça login novamente.';

  @override
  String get accountsErrorFallback =>
      'Ocorreu um erro ao gerenciar suas contas.';

  @override
  String get accountsErrorSaveFailed =>
      'Falha ao salvar a conta. Tente novamente.';

  @override
  String get accountsErrorDeleteFailed =>
      'Falha ao deletar a conta. Tente novamente.';

  @override
  String get categoriesTitle => 'Categorias';

  @override
  String get categoriesSubtitle => 'Curadoria do seu fluxo de gastos.';

  @override
  String get categoriesFinancialArchitect => 'ARQUITETO FINANCEIRO';

  @override
  String get categoriesIncome => 'Receitas';

  @override
  String get categoriesExpense => 'Despesas';

  @override
  String get categoriesEmptyIncome =>
      'Nenhuma categoria de receita encontrada.';

  @override
  String get categoriesEmptyExpense =>
      'Nenhuma categoria de despesa encontrada.';

  @override
  String get categoriesEmpty => 'Nenhuma categoria salva ainda.';

  @override
  String get categoriesBudgetUsed => 'Dados orçamentários pendentes';

  @override
  String get categoriesNewCategory => 'Nova Categoria';

  @override
  String get categoriesEditCategory => 'Editar Categoria';

  @override
  String get categoriesMostActive => 'MAIS ATIVA';

  @override
  String categoriesTransactionCount(int count) {
    return '$count TRNS';
  }

  @override
  String get categoriesNameLabel => 'NOME DA CATEGORIA';

  @override
  String get categoriesNameHint => 'ex. Assinaturas';

  @override
  String get categoriesSelectIcon => 'SELECIONAR ÍCONE';

  @override
  String get categoriesSelectColor => 'COR SEMÂNTICA';

  @override
  String get categoriesSave => 'Salvar Categoria';

  @override
  String get profilePremiumMember => 'MEMBRO PREMIUM';

  @override
  String get profileCancel => 'Cancelar';

  @override
  String get profileExclude => 'Excluir';

  @override
  String get profileLanguage => 'Idioma';

  @override
  String get profileLanguageEn => 'Inglês-EUA';

  @override
  String get profileLanguagePt => 'Português-BR';

  @override
  String get profileNotifications => 'Notificações';

  @override
  String get profilePushAlerts => 'Alertas Automáticos';

  @override
  String get profilePushAlertsDesc => 'Contas, lembretes, atualizações';

  @override
  String get profileLogOut => 'Sair da Conta';

  @override
  String get profileSecurity => 'Segurança Biométrica';

  @override
  String get profileSecurityDesc => 'Bloqueia o acesso ao app';

  @override
  String get profileBiometricsNotSupported =>
      'Este dispositivo não possui suporte biométrico ativo.';

  @override
  String get profileBiometricsAuthFailed =>
      'Autenticação cancelada ou incorreta.';

  @override
  String get profileBiometricsLockedOut =>
      'Muitas tentativas falhas. A autenticação biométrica foi bloqueada temporariamente.';

  @override
  String get profileBiometricsNotEnrolled =>
      'Nenhuma biometria cadastrada neste dispositivo. Configure a biometria nas configurações do sistema.';

  @override
  String get biometricLockTitle => 'Acesso Bloqueado';

  @override
  String get biometricLockDescription =>
      'Sua privacidade é nossa prioridade. Para acessar o DueDay, confirme sua identidade utilizando biometria.';

  @override
  String get biometricUnlockButton => 'Desbloquear Aplicativo';

  @override
  String get profileTheme => 'Tema';

  @override
  String get profileThemeSystem => 'Padrão do Sistema';

  @override
  String get profileThemeLight => 'Modo Claro';

  @override
  String get profileThemeDark => 'Modo Escuro';

  @override
  String get profileChangePhoto => 'Alterar Foto';

  @override
  String get profileTakePhoto => 'Tirar Foto';

  @override
  String get profileChooseFromGallery => 'Escolher da Galeria';

  @override
  String get profilePhotoTooLargeError =>
      'Essa imagem é muito grande. Tente outra foto.';

  @override
  String get profilePhotoPickError =>
      'Não foi possível atualizar sua foto. Tente novamente.';

  @override
  String get notificationsTitle => 'Notificações';

  @override
  String get notifAppUpdateTitle => 'Atualização do Sistema';

  @override
  String get notifAppUpdateDesc =>
      'Os termos de uso da plataforma foram atualizados.';

  @override
  String get notifCardDueDateTitle => 'Conta de Luz vence amanhã';

  @override
  String get notifCardDueDateDesc =>
      'Evite juros e multas realizando o pagamento da sua conta de luz até amanhã.';

  @override
  String get notifCardDepositTitle => 'Novo depósito recebido';

  @override
  String get notifCardDepositDesc =>
      'Um depósito de R\$ 5.500,00 foi processado com sucesso no seu Vault.';

  @override
  String get notifCardReminderTitle => 'Lembrete: fatura Cartão';

  @override
  String get notifCardReminderDesc =>
      'Sua fatura do cartão está próxima do vencimento. Valor atual: R\$ 2.450,00.';

  @override
  String get notifJustNow => 'Agora mesmo';

  @override
  String get notifHoursAgo => 'Há 4 horas';

  @override
  String get notifYesterday => 'Ontem';

  @override
  String get notifDaysAgo => 'Há 3 dias';

  @override
  String get notificationsGroupNew => 'Novas';

  @override
  String get notificationsGroupEarlier => 'Anteriores';

  @override
  String get notificationsUrgent => 'URGENTE';

  @override
  String get notificationsEnd => 'Fim das notificações';

  @override
  String get notificationsEmptyTitle => 'Tudo em dia!';

  @override
  String get notificationsEmptyDesc =>
      'Você não tem nenhuma notificação pendente no momento.';

  @override
  String get notificationsErrorLoading => 'Erro ao carregar notificações.';

  @override
  String get notificationsErrorSaveFailed =>
      'Falha ao atualizar a notificação.';

  @override
  String get notificationsErrorDeleteFailed =>
      'Falha ao excluir a notificação.';

  @override
  String get notificationsMarkAllAsRead => 'Marcar todas como lidas';

  @override
  String notifMinutesAgo(int count) {
    return 'Há $count minuto(s)';
  }

  @override
  String notifHoursAgoCount(int count) {
    return 'Há $count hora(s)';
  }

  @override
  String notifDaysAgoCount(int count) {
    return 'Há $count dia(s)';
  }

  @override
  String get transactionsFilterIncome => 'Receitas';

  @override
  String get transactionsFilterExpense => 'Despesas';

  @override
  String get transactionsEmpty => 'Nenhuma transação encontrada.';

  @override
  String get transactionsPaid => 'Paga';

  @override
  String get transactionsPending => 'Pendente';

  @override
  String get transactionsSectionUpcoming => 'Próximos';

  @override
  String get transactionsSectionLastWeek => 'Última Semana';

  @override
  String get transactionsSectionLastMonth => 'Último Mês';

  @override
  String get transactionsSectionPast => 'Passados';

  @override
  String get transactionsNew => 'Nova Transação';

  @override
  String get transactionsAmount => 'VALOR';

  @override
  String get transactionsConfirm => 'Confirmar Transação';

  @override
  String get transactionsDate => 'DATA DA TRANSAÇÃO';

  @override
  String get transactionsCategory => 'CATEGORIA';

  @override
  String get transactionsAccountFrom => 'DA CONTA';

  @override
  String get transactionsAccountTo => 'PARA CONTA';

  @override
  String get transactionsRecurrence => 'RECORRÊNCIA';

  @override
  String get transactionsNotesLabel => 'NOTAS E LEMBRETES';

  @override
  String get transactionsNotesHint => 'Adicione uma nota descritiva...';

  @override
  String get transactionsPaidStatus => 'STATUS DE PAGAMENTO';

  @override
  String get transactionsFrequencyWeekly => 'SEMANAL';

  @override
  String get transactionsFrequencyBiWeekly => 'QUINZENAL';

  @override
  String get transactionsFrequencyMonthly => 'MENSAL';

  @override
  String get transactionsFrequencyYearly => 'ANUAL';

  @override
  String get transactionsTypeExpense => 'DESPESA';

  @override
  String get transactionsTypeIncome => 'RECEITA';

  @override
  String get transactionsTypeTransfer => 'TRANSFERÊNCIA';

  @override
  String get transactionsSavedSuccess => 'Transação salva!';

  @override
  String get transactionsSave => 'Salvar Transação';

  @override
  String get transactionsSelectCategory => 'Selecionar Categoria';

  @override
  String get transactionsSelectAccount => 'Selecionar Conta';

  @override
  String get transactionsNoCategory => 'Sem categoria';

  @override
  String get transactionsNoAccount => 'Sem conta';

  @override
  String get transactionsDescriptionLabel => 'DESCRIÇÃO';

  @override
  String get transactionsDescriptionHint => 'Do que foi? ex.: Padaria';

  @override
  String get transactionsDescriptionRequired => 'Informe uma descrição';

  @override
  String get transactionsAmountRequired => 'Informe um valor';

  @override
  String get transactionsAccountLabel => 'CONTA';

  @override
  String get transactionsRepeat => 'REPETIR';

  @override
  String get transactionsRepeatNone => 'Não repete';

  @override
  String get transactionsRepeatMonthly => 'Mensal';

  @override
  String get transactionsRepeatYearly => 'Anual';

  @override
  String get transactionsMoreOptions => 'Mais opções';

  @override
  String get billReminderChannelName => 'Lembretes de contas';

  @override
  String get billReminderChannelDescription =>
      'Avisos antes do vencimento das suas contas e faturas';

  @override
  String get cardBillReminderTitle => 'Fatura do cartão perto de vencer';

  @override
  String cardBillReminderBody(String account, String date) {
    return '$account: fatura vence em $date';
  }

  @override
  String get cardBillReminderTodayTitle => 'Fatura do cartão vence hoje';

  @override
  String cardBillReminderTodayBody(String account) {
    return '$account: fatura vence hoje';
  }

  @override
  String get transactionsEditTransaction => 'Editar Transação';

  @override
  String get transactionsAddTransaction => 'Nova Transação';

  @override
  String get transactionsDeleteTransaction => 'Excluir Transação';

  @override
  String get transactionsConfirmDelete =>
      'Tem certeza que deseja excluir esta transação?';

  @override
  String get transactionsMarkAsPaid => 'Marcar como Pago';

  @override
  String get transactionsDetailTitle => 'Detalhes da Transação';

  @override
  String get transactionsErrorNotFound => 'Transação não encontrada.';

  @override
  String get transactionsErrorNotAuthenticated =>
      'Usuário não autenticado. Faça login novamente.';

  @override
  String get transactionsErrorFallback =>
      'Ocorreu um erro ao gerenciar suas transações.';

  @override
  String get transactionsErrorSaveFailed =>
      'Falha ao salvar a transação. Tente novamente.';

  @override
  String get transactionsErrorDeleteFailed =>
      'Falha ao excluir a transação. Tente novamente.';

  @override
  String get statementImportTitle => 'Importar Extrato';

  @override
  String get statementImportIntroTitle => 'Importe um extrato bancário';

  @override
  String get statementImportIntroBody =>
      'Selecione um arquivo OFX ou CSV exportado do seu banco para importar as transações.';

  @override
  String get statementImportSelectFile => 'Selecionar Arquivo';

  @override
  String get statementImportParsing => 'Lendo extrato...';

  @override
  String statementImportSectionDuplicate(int count) {
    return 'Já importadas ($count)';
  }

  @override
  String get statementImportSelectCategory => 'Selecionar categoria';

  @override
  String statementImportConfirmButton(int count) {
    return 'Importar $count transações';
  }

  @override
  String statementImportSuccessMessage(
    int imported,
    int matched,
    int duplicates,
    int excluded,
  ) {
    return '$imported transações importadas, $matched vinculadas a contas agendadas, $duplicates duplicatas ignoradas, $excluded ignoradas.';
  }

  @override
  String get statementImportErrorFallback =>
      'Ocorreu um erro ao importar o extrato.';

  @override
  String get statementImportErrorUnsupportedFormat =>
      'Formato de arquivo não suportado. Selecione um arquivo OFX ou CSV.';

  @override
  String get statementImportErrorParseFailed =>
      'Não foi possível ler o arquivo do extrato.';

  @override
  String get statementImportErrorEmpty =>
      'Nenhuma transação encontrada no extrato.';

  @override
  String get statementImportErrorPersistFailed =>
      'Falha ao importar as transações. Tente novamente.';

  @override
  String get transactionsNotificationOverdueTitle => 'Conta atrasada!';

  @override
  String transactionsNotificationOverdueBody(
    String description,
    String amount,
    String date,
  ) {
    return 'A transação \'$description\' de $amount está atrasada desde $date.';
  }

  @override
  String get transactionsNotificationDueTodayTitle => 'Conta vence hoje!';

  @override
  String transactionsNotificationDueTodayBody(
    String description,
    String amount,
  ) {
    return 'Sua transação \'$description\' de $amount vence hoje. Realize o pagamento!';
  }

  @override
  String get transactionsNotificationDueTomorrowTitle => 'Conta vence amanhã!';

  @override
  String transactionsNotificationDueTomorrowBody(
    String description,
    String amount,
  ) {
    return 'Sua transação \'$description\' de $amount vence amanhã.';
  }

  @override
  String get scheduleTitle => 'Agenda Financeira';

  @override
  String get scheduleSummaryWeeklyOverview => 'Visão Semanal';

  @override
  String get scheduleSummaryTotalPaid => 'Total Pago';

  @override
  String get scheduleSummaryToPay => 'A Pagar';

  @override
  String get scheduleSummaryNextIncome => 'Próxima Receita';

  @override
  String get scheduleSummaryEstimatedArrival => 'Chegada Prevista';

  @override
  String get scheduleTimelineTitle => 'Linha do Tempo & Agenda';

  @override
  String get scheduleStatusPaid => 'Pago';

  @override
  String get scheduleStatusOverdue => 'Atrasado';

  @override
  String get scheduleStatusDueSoon => 'Vence Logo';

  @override
  String get scheduleStatusScheduled => 'Agendado';

  @override
  String get scheduleMarkAsPaid => 'Marcar como Pago';

  @override
  String get notAvailable => 'N/A';

  @override
  String get splashAppName => 'DueDay';

  @override
  String get splashTagline => 'Suas finanças, no dia certo.';

  @override
  String get splashLogoSemanticLabel => 'Logo do DueDay';

  @override
  String get dateToday => 'Hoje';

  @override
  String get validatorRequired => 'Campo obrigatório';

  @override
  String get hintSelect => 'Selecione';

  @override
  String get filters => 'Filtros';

  @override
  String get clear => 'Limpar';

  @override
  String get category => 'Categoria';

  @override
  String get type => 'Tipo';

  @override
  String get frequency => 'Frequência';

  @override
  String get all => 'Todos';

  @override
  String get income => 'Receita';

  @override
  String get expense => 'Despesa';

  @override
  String get transfer => 'Transferência';

  @override
  String get period => 'Período';

  @override
  String get transactionsFrequencyNone => 'ÚNICA';

  @override
  String get commonAdd => 'Adicionar';

  @override
  String get commonSeeAll => 'Ver tudo';

  @override
  String get profileDefaultUserName => 'Usuário';

  @override
  String get categoriesErrorNotFound => 'Categoria não encontrada.';

  @override
  String get categoriesErrorNotAuthenticated =>
      'Usuário não autenticado. Por favor, faça login novamente.';

  @override
  String get categoriesErrorFallback =>
      'Ocorreu um erro ao gerenciar suas categorias.';

  @override
  String get categoriesErrorSaveFailed =>
      'Falha ao salvar a categoria. Tente novamente.';

  @override
  String get categoriesErrorDeleteFailed =>
      'Falha ao deletar a categoria. Tente novamente.';

  @override
  String get dashboardErrorFallback => 'Ocorreu um erro ao carregar o painel.';

  @override
  String get scheduleErrorFallback => 'Ocorreu um erro ao carregar sua agenda.';

  @override
  String get scheduleErrorNotAuthenticated =>
      'Usuário não autenticado. Por favor, faça login novamente.';

  @override
  String get scheduleActionErrorFallback =>
      'Falha ao atualizar sua agenda. Tente novamente.';

  @override
  String get accountsCategoryChecking => 'Conta corrente';

  @override
  String get accountsCategoryCash => 'Dinheiro';

  @override
  String get accountsDueDayInvalid =>
      'Informe um dia de vencimento entre 1 e 31.';

  @override
  String accountsDueDayValue(int day) {
    return 'Vence dia $day';
  }

  @override
  String get categoriesSystemInvestment => 'Investimento';

  @override
  String get categoriesSystemIgnored => 'Ignorado';

  @override
  String get categoriesSystemProtected =>
      'Categoria do sistema: não pode ser renomeada nem excluída.';

  @override
  String get categoriesDefaultFood => 'Alimentação';

  @override
  String get categoriesDefaultGroceries => 'Mercado';

  @override
  String get categoriesDefaultTransport => 'Transporte';

  @override
  String get categoriesDefaultHousing => 'Moradia';

  @override
  String get categoriesDefaultBills => 'Contas';

  @override
  String get categoriesDefaultHealth => 'Saúde';

  @override
  String get categoriesDefaultLeisure => 'Lazer';

  @override
  String get categoriesDefaultShopping => 'Compras';

  @override
  String get categoriesDefaultSubscriptions => 'Assinaturas';

  @override
  String get categoriesDefaultEducation => 'Educação';

  @override
  String get categoriesDefaultOther => 'Outros';

  @override
  String get categoriesDefaultSalary => 'Salário';

  @override
  String get categoriesDefaultOtherIncome => 'Outras receitas';

  @override
  String get dashboardPreviousMonth => 'Mês anterior';

  @override
  String get dashboardNextMonth => 'Próximo mês';

  @override
  String get dashboardInvested => 'Investido';

  @override
  String get dashboardUncategorized => 'Sem categoria';

  @override
  String get profileDeleteAllData => 'Apagar todos os meus dados';

  @override
  String get profileDeleteAllDataTitle => 'Apagar todos os seus dados?';

  @override
  String get profileDeleteAllDataConfirm =>
      'Todas as suas contas, categorias e transações serão apagadas. Seu login e suas preferências continuam. Isso não pode ser desfeito.';

  @override
  String get profileDeleteAllDataSuccess => 'Seus dados foram apagados.';

  @override
  String get profileDeleteAllDataError =>
      'Não foi possível apagar seus dados. Tente novamente.';

  @override
  String statementImportSectionUncategorized(int count) {
    return 'Sem categoria ($count)';
  }

  @override
  String statementImportSectionCategorized(int count) {
    return 'Categorizadas ($count)';
  }

  @override
  String statementImportMatchPays(String description, String date) {
    return 'Paga $description · $date';
  }

  @override
  String get statementImportMatchNone => 'Não vinculada a uma conta agendada';

  @override
  String get statementImportMatchSheetTitle => 'Qual conta agendada isto paga?';

  @override
  String get statementImportMatchNotThis => 'Não é esta';

  @override
  String get statementImportNewAccount => '+ Nova conta';

  @override
  String get profileImportReminder =>
      'Lembrete semanal de importação (domingos, 19h)';

  @override
  String get profileImportReminderDesc =>
      'Um lembrete para importar seu extrato mais recente';

  @override
  String get importReminderTitle => 'Hora de importar seu extrato do Nubank';

  @override
  String get importReminderBody => 'Leva só alguns minutos.';

  @override
  String get importReminderChannelName => 'Lembrete semanal de importação';

  @override
  String get importReminderChannelDescription =>
      'Lembra você, todo domingo à noite, de importar seu extrato';

  @override
  String get navSchedule => 'Agenda';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get addActionImport => 'Importar extrato';

  @override
  String get addActionManual => 'Adicionar manualmente';

  @override
  String dashboardSpentIn(String month) {
    return 'Gasto em $month';
  }

  @override
  String dashboardVsUp(int percent, String month) {
    return '↑ $percent% vs $month';
  }

  @override
  String dashboardVsDown(int percent, String month) {
    return '↓ $percent% vs $month';
  }

  @override
  String dashboardVsSame(String month) {
    return 'Igual a $month';
  }

  @override
  String dashboardPlanned(String amount) {
    return 'Previsto até o fim do mês: $amount';
  }

  @override
  String dashboardPlannedWithBills(String amount, String pending, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contas',
      one: '1 conta',
    );
    return 'Previsto até o fim do mês: $amount (+ $pending em $_temp0)';
  }

  @override
  String dashboardUncategorizedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sem categoria',
      one: '$count sem categoria',
    );
    return '$_temp0';
  }

  @override
  String get dashboardManageCategories => 'Gerenciar categorias';

  @override
  String get dashboardDueOverdue => 'Atrasada';

  @override
  String get categoryDetailEdit => 'Editar categoria';

  @override
  String get transactionsAllMonths => 'Todos os meses';

  @override
  String get transactionsFilterAccount => 'Conta';

  @override
  String get transactionsAllAccounts => 'Todas as contas';

  @override
  String get transactionsAllCategories => 'Todas as categorias';

  @override
  String get transactionsSearchHint => 'Buscar descrição';

  @override
  String get transactionsClearFilters => 'Limpar filtros';

  @override
  String get transactionsThisMonth => 'Este mês';

  @override
  String get navAccount => 'Contas';
}
