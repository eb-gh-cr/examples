def snippets_to_tree(snippets, params = {}, &block)
  params[:markdown_levels] = markdown_levels(params) if params[:for_markdown] && params[:parent]
  root_snippets = select_root_snippets(snippets, params)
  remaining_snippets = snippets - root_snippets
  root_snippets.reverse! if params[:for_markdown] || params[:reverse]

  process_snippets(root_snippets, remaining_snippets, params, &block)
end

private

def select_root_snippets(snippets, params)
  params[:root] || snippets.select { |s| s.parent_inline_subtask_id.nil? }
end

def process_snippets(root_snippets, remaining_snippets, params, &block)
  root_snippets.each_with_object([]) do |snippet, result|
    initialize_snippet_level_and_color(snippet)

    if params[:for_markdown]
      process_markdown_snippet(snippet, remaining_snippets, params, result, &block)
    else
      process_regular_snippet(snippet, remaining_snippets, params, result, &block)
    end
  end
end

def initialize_snippet_level_and_color(snippet)
  snippet.level = 0
  snippet.color = snippet.data['color']
end

def process_markdown_snippet(snippet, remaining_snippets, params, result, &block)
  params = params.dup
  params[:markdown_print] = true

  if should_print_markdown?(snippet, params)
    set_markdown_levels(params, snippet)
    result << [snippet, params]
    yield_linked_task(snippet, &block) if snippet.flags['link_to_task']
    process_child_snippets(result, snippet.level + 1, snippet.id, remaining_snippets,
                          params.merge(markdown_print: true, parent: snippet), &block)
  else
    params[:header_level] = 1
    process_child_snippets(result, snippet.level, snippet.id, remaining_snippets,
                          params.merge(markdown_print: false, parent: snippet), &block)
  end
end

def process_regular_snippet(snippet, remaining_snippets, params, result, &block)
  return if snippet.flags['link_replaced_by_task']

  result << snippet
  return if snippet_folded?(snippet, params)

  process_child_snippets(result, snippet.level + 1, snippet.id, remaining_snippets,
                        params.merge(parent: snippet), &block)
end

def should_print_markdown?(snippet, params)
  (params[:markdown_print] && !snippet.flags['markdown:hide'] && !hide_children?(params)) ||
    snippet.flags['markdown:show']
end

def set_markdown_levels(params, snippet)
  if params[:parent].flags['markdown:list']
    params[:list_level] = 1
  else
    params[:header_level] = 2
  end
end

def yield_linked_task(snippet, &block)
  yield ::Snippet.find(snippet.data['task_link_id']) if snippet.flags['link_to_task']
end

def snippet_folded?(snippet, params)
  snippet.inline_subtask_folded? &&
    !params[:show_all_unfolded] &&
    !(params[:root] && params[:root].include?(snippet)) # not fold node filter root snippet
end

def process_child_snippets(result, level, parent_id, snippets, params, &block)
  snippets_to_tree_(result, level, parent_id, snippets, params, &block)
end
