require_relative 'types'

class ReplicationEngine
  def initialize(source_db, target_db)
    @source = source_db
    @target = target_db
  end

  def replicate!
    summary = {}
    @source.tables.each do |table_name, source_table|
      target_table = @target.table(table_name)
      unless target_table
        @target.add_table(table_name, source_table.primary_key)
        target_table = @target.table(table_name)
      end
      source_rows = source_table.rows_by_pk
      target_rows = target_table.rows_by_pk

      source_rows.each do |pk, src_row|
        tgt_row = target_rows[pk]
        if tgt_row
          if src_row != tgt_row
            target_table.update_row(pk, src_row)
            summary[table_name] ||= []
            summary[table_name] << { action: 'update', pk: pk }
          end
        else
          target_table.add_row(src_row)
          summary[table_name] ||= []
          summary[table_name] << { action: 'insert', pk: pk }
        end
      end

      target_rows.each do |pk, _|
        unless source_rows.key?(pk)
          target_table.delete_row(pk)
          summary[table_name] ||= []
          summary[table_name] << { action: 'delete', pk: pk }
        end
      end
    end
    summary
  end
end
