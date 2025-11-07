      def snippets_to_tree_(arr, level, parent_id, snippets, params = {}, &block)
        nodes = collect_child_nodes!(snippets, parent_id)
        process_nodes(nodes, arr, level, parent_id, snippets, params, &block)
      end

      private

      def collect_child_nodes!(snippets, parent_id)
        nodes = []
        snippets.reject! do |s|
          if s.parent_inline_subtask_id == parent_id
            nodes << s
            true
          end
        end
        nodes
      end

      def process_nodes(nodes, arr, level, parent_id, snippets, params, &block)
        nodes = reverse_nodes_if_needed(nodes, params)
        nodes.each do |node|
          process_single_node(node, arr, level, parent_id, snippets, params, &block)
        end
      end

      def reverse_nodes_if_needed(nodes, params)
        nodes = nodes.reverse if params[:for_markdown] || params[:reverse]
        nodes = nodes.reverse if params[:for_markdown] && params[:parent] && params[:parent].flags['markdown:reverse']
        nodes
      end

      def process_single_node(node, arr, level, parent_id, snippets, params, &block)
        node.level = level
        node.color = node.link? ? node.target.data['color'] : node.data['color']

        if params[:for_markdown]
          process_markdown_node(node, arr, level, parent_id, snippets, params, &block)
        else
          process_regular_node(node, arr, level, parent_id, snippets, params, &block)
        end
      end

      def process_markdown_node(node, arr, level, parent_id, snippets, params, &block)
        if should_print_markdown_node?(node, params)
          params = prepare_markdown_params(node, params.dup)
          arr << [node, params]

          yield ::Snippet.find(node.data['task_link_id']) if node.flags['link_to_task']

          level_ = node.level + 1
          params_ = params.merge(markdown_print: true, parent: node)
        else
          level_ = level
          params_ = params.merge(markdown_print: false, parent: node)
        end
        snippets_to_tree_(arr, level_, node.id, snippets, params_, &block)
      end

      def should_print_markdown_node?(node, params)
        (params[:markdown_print] && !node.flags['markdown:hide'] && !hide_children?(params)) ||
          node.flags['markdown:show'] ||
          (params[:parent].flags['markdown:show_children'] && !node.flags['markdown:hide'])
      end

      def prepare_markdown_params(node, params)
        header_levels = params[:markdown_levels] || 3

        if params[:list_level] ||
           (params[:header_level] >= header_levels && !params[:parent].flags['markdown:header']) ||
           params[:parent].flags['markdown:list']
          params[:list_level] ||= 0
          params[:list_level] += 1
        else
          params[:header_level] ||= 0
          params[:header_level] += 1
        end
        params
      end

      def process_regular_node(node, arr, level, parent_id, snippets, params, &block)
        return if node.flags['link_replaced_by_task']

        arr << node
        return if node.inline_subtask_folded? && !params[:show_all_unfolded]

        params_ = params.merge(parent: node)
        snippets_to_tree_(arr, node.level + 1, node.id, snippets, params_, &block)
      end
