defmodule ElixirTodoListWeb.TodoLive do
  # --- 1. SETUP DO MÓDULO ---
  use ElixirTodoListWeb, :live_view

  # Atalhos (Aliases)
  alias ElixirTodoList.Repo
  alias ElixirTodoList.Task

  # Importa os componentes de UI (como <.form> e <.input>)
  import ElixirTodoListWeb.CoreComponents

  # --- 2. O "CONSTRUTOR" (CARREGAMENTO INICIAL) ---
  @impl true
  def mount(_params, _session, socket) do
    tasks = Repo.all(Task) # Lê do banco de dados
    changeset = Task.changeset(%Task{}, %{}) # Cria um "molde" vazio
    form = to_form(changeset) # Converte para o formulário de UI

    socket =
      assign(socket,
        tasks: tasks,
        form: form  # Atribui o formulário ao estado
      )

    {:ok, socket}
  end

  # --- 3. O "CORAÇÃO" (LIDANDO COM EVENTOS) ---

  # (Nós DELETAMOS o handle_event("update_form", ...) - to_form() cuida disso!)

  @impl true
  def handle_event("save_task", %{"task" => task_params}, socket) do
    # 1. Cria um changeset com os dados do formulário
    changeset = Task.changeset(%Task{}, task_params)

    # 2. Atribui o resultado do 'case' para corrigir o bug do "F5"
    socket_atualizado =
      case Repo.insert(changeset) do
        # 3A. SUCESSO!
        {:ok, _new_task} ->
          novo_changeset_vazio = Task.changeset(%Task{}, %{})

          socket
          |> assign(:tasks, Repo.all(Task)) # Recarrega as tarefas
          |> assign(:form, to_form(novo_changeset_vazio)) # Reseta o formulário
          |> put_flash(:info, "Tarefa salva com sucesso!")

        # 3B. FALHA!
        {:error, failed_changeset} ->
          # A validação falhou (ex: título em branco)
          # Apenas re-atribui o formulário *com os erros*
          assign(socket, form: to_form(failed_changeset))
      end

    # 4. Retorna o socket atualizado
    {:noreply, socket_atualizado}
  end

  # ... (depois do handle_event "save_task")

  # "Pega" o evento de clique no botão "X"
  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    # 1. Busca a tarefa no banco de dados.
    #    Usamos Repo.get! que trava se o ID não for encontrado
    #    (o que é bom, pois ele não deveria ser clicável se não existir).
    task = Repo.get!(Task, id)

    # 2. Deleta a tarefa.
    Repo.delete(task)

    # 3. Recarrega a lista de tarefas do banco de dados
    #    para atualizar a UI.
    socket = assign(socket, tasks: Repo.all(Task))

    # 4. Retorna o socket atualizado.
    {:noreply, socket}
  end

  @impl true
  def handle_event("toggle_complete", %{"id" => id, "task" => task_params}, socket) do
    # 1. Busca a tarefa no banco de dados
    task = Repo.get!(Task, id)

    # 2. O "Aha!" do Checkbox:
    #    - Se marcado, task_params é %{"completed" => "true"}
    #    - Se desmarcado, task_params é %{}
    #    Map.has_key? verifica se a chave "completed" existe.
    completed_status = Map.has_key?(task_params, "completed")

    # 3. Cria um changeset para a *atualização*
    changeset = Task.changeset(task, %{completed: completed_status})

    # 4. Atualiza o banco de dados
    Repo.update(changeset)

    # 5. Recarrega a lista de tarefas para atualizar a UI
    socket = assign(socket, tasks: Repo.all(Task))
    {:noreply, socket}
  end

  # --- 4. O "DESENHISTA" (RENDERIZAÇÃO) ---
  @impl true
  def render(assigns) do
    ~H"""
    <div class="w-full max-w-lg mx-auto mt-12 p-6 bg-white rounded-lg shadow-md">
      <h1 class="text-3xl font-bold mb-6 text-center text-gray-800">Minha Lista de Tarefas (com DB!)</h1>

      <%# O formulário agora usa @form %>
      <.form for={@form} id="task-form" phx-submit="save_task" >
        <.input
          field={@form[:title]}
          type="text"
          label="Nova Tarefa"
          placeholder="O que precisa ser feito?"
          />
        <.button variant="primary" phx-disable-with="Salvando...">Adicionar Tarefa</.button>
      </.form>

      <%# --- A LISTA DE TAREFAS --- %>
      <div class="mt-8">
        <ul id="task-list">
          <li :for={task <- @tasks} class="flex justify-between items-center p-3 border-b">


          <% task_form = Task.changeset(task, %{}) |> to_form() %>

            <.form
              for={task_form}
              phx-change="toggle_complete"
              phx-value-id={task.id}
              class="flex-grow"
            >
              <div class="flex items-center space-x-4">
                <.input
                  type="checkbox"
                  field={task_form[:completed]}
                  class="flex-shrink-0"
                />

                <%# 4. Usamos um <label> separado para controle total do estilo %>
                <label class={if task.completed, do: "line-through text-gray-500", else: "text-gray-900"}>
                  <%= task.title %>
                </label>
              </div>
            </.form>

            <.button
              type="button"
              phx-click="delete"
              phx-value-id={task.id}
              class="!p-2 !bg-red-600 hover:!bg-red-700 text-white font-bold rounded-full"
            >
              &times; <%# Renderiza um "X" %>
            </.button>
          </li>
        </ul>
      </div>
    </div>
    """
  end
end
