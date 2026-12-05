`timescale 1ns/1ps

module tb_omsp_register_file;

// DUT signals
logic        cpuoff, gie, oscoff, scg1;
logic [15:0] pc_sw;
logic        pc_sw_wr;
logic [15:0] reg_dest, reg_src;
logic  [3:0] status;
logic  [3:0] alu_stat;
logic  [3:0] alu_stat_wr;
logic        inst_bw;
logic [15:0] inst_dest, inst_src;
logic        mclk = 0;
logic [15:0] pc;
logic        puc;
logic [15:0] reg_dest_val;
logic        reg_dest_wr;
logic        reg_pc_call;
logic [15:0] reg_sp_val;
logic        reg_sp_wr;
logic        reg_sr_wr;
logic        reg_sr_clr;
logic        reg_incr;

// DUT instantiation
omsp_register_file dut (
    .cpuoff(cpuoff),
    .gie(gie),
    .oscoff(oscoff),
    .pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr),
    .reg_dest(reg_dest),
    .reg_src(reg_src),
    .scg1(scg1),
    .status(status),
    .alu_stat(alu_stat),
    .alu_stat_wr(alu_stat_wr),
    .inst_bw(inst_bw),
    .inst_dest(inst_dest),
    .inst_src(inst_src),
    .mclk(mclk),
    .pc(pc),
    .puc(puc),
    .reg_dest_val(reg_dest_val),
    .reg_dest_wr(reg_dest_wr),
    .reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val),
    .reg_sp_wr(reg_sp_wr),
    .reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr),
    .reg_incr(reg_incr)
);

// Clock generation
always #5 mclk = ~mclk;

// Helper task: apply reset
task apply_reset;
    begin
        puc = 1;
        reg_dest_wr = 0;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        reg_pc_call = 0;
        inst_bw = 0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        reg_dest_val = 16'h0000;
        reg_sp_val = 16'h0000;
        pc = 16'h0000;
        @(negedge mclk);
        @(negedge mclk);
        puc = 0;
        @(negedge mclk);
    end
endtask

// Helper task: wait for clock edge
task wait_clk;
    begin
        @(negedge mclk);
    end
endtask

// Helper task: read register via source mux
task read_reg_src(input [15:0] sel, output [15:0] value);
    begin
        @(negedge mclk);
        inst_src = sel;
        wait_clk;
        value = reg_src;
        inst_src = 16'h0000;
    end
endtask

// Helper task: read register via destination mux
task read_reg_dest(input [15:0] sel, output [15:0] value);
    begin
        @(negedge mclk);
        inst_dest = sel;
        wait_clk;
        value = reg_dest;
        inst_dest = 16'h0000;
    end
endtask

// Helper task: write to destination register
task write_dest(input [15:0] dest_sel, input [15:0] value, input bw);
    begin
        @(negedge mclk);
        inst_dest = dest_sel;
        reg_dest_val = value;
        reg_dest_wr = 1;
        inst_bw = bw;
        wait_clk;
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        inst_bw = 0;
    end
endtask

// Helper task: write to stack pointer
task write_sp(input [15:0] value);
    begin
        @(negedge mclk);
        reg_sp_val = value;
        reg_sp_wr = 1;
        wait_clk;
        reg_sp_wr = 0;
    end
endtask

// Helper task: increment source register
task incr_src(input [15:0] src_sel, input bw);
    begin
        @(negedge mclk);
        inst_src = src_sel;
        reg_incr = 1;
        inst_bw = bw;
        wait_clk;
        reg_incr = 0;
        inst_src = 16'h0000;
        inst_bw = 0;
    end
endtask

// Helper task: write status register
task write_sr(input [15:0] value);
    begin
        @(negedge mclk);
        reg_dest_val = value;
        reg_dest_wr = 1;
        inst_dest = 16'h0004;
        reg_sr_wr = 1;
        wait_clk;
        reg_dest_wr = 0;
        reg_sr_wr = 0;
        inst_dest = 16'h0000;
    end
endtask

// Helper task: clear status register
task clear_sr;
    begin
        @(negedge mclk);
        reg_sr_clr = 1;
        wait_clk;
        reg_sr_clr = 0;
    end
endtask

// Helper task: check register value via source mux
task check_reg_src(input [15:0] sel, input [15:0] expected, input string msg);
    logic [15:0] actual;
    begin
        read_reg_src(sel, actual);
        if (actual !== expected) begin
            $fatal(1, "FAIL: %s reg_src = %04h, expected %04h", msg, actual, expected);
        end
    end
endtask

// Helper task: check register value via destination mux
task check_reg_dest(input [15:0] sel, input [15:0] expected, input string msg);
    logic [15:0] actual;
    begin
        read_reg_dest(sel, actual);
        if (actual !== expected) begin
            $fatal(1, "FAIL: %s reg_dest = %04h, expected %04h", msg, actual, expected);
        end
    end
endtask

// Helper task: check output
task check_output(input [15:0] actual, input [15:0] expected, input string msg);
    begin
        if (actual !== expected) begin
            $fatal(1, "FAIL: %s got %04h, expected %04h", msg, actual, expected);
        end
    end
endtask

// Helper task: check single bit output
task check_bit(input logic actual, input logic expected, input string msg);
    begin
        if (actual !== expected) begin
            $fatal(1, "FAIL: %s got %0b, expected %0b", msg, actual, expected);
        end
    end
endtask

// Test: REQ_RESET
task test_reset;
    logic [15:0] val;
    begin
        // puc_asserted
        apply_reset;
        for (int i = 1; i <= 15; i++) begin
            check_reg_src(16'h0001 << i, 16'h0000, "REQ_RESET puc_asserted");
        end
        check_bit(cpuoff, 0, "REQ_RESET cpuoff");
        check_bit(gie, 0, "REQ_RESET gie");
        check_bit(oscoff, 0, "REQ_RESET oscoff");
        check_bit(scg1, 0, "REQ_RESET scg1");
        check_output(status, 4'h0, "REQ_RESET status");
        
        // puc_with_dest_write
        @(negedge mclk);
        puc = 1;
        reg_dest_wr = 1;
        inst_dest = 16'h0008;
        reg_dest_val = 16'hA5A5;
        wait_clk;
        check_reg_src(16'h0008, 16'h0000, "REQ_RESET puc_with_dest_write");
        puc = 0;
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        
        // puc_with_sr_write
        @(negedge mclk);
        puc = 1;
        reg_sr_wr = 1;
        reg_dest_val = 16'h00FF;
        inst_dest = 16'h0004;
        wait_clk;
        check_reg_src(16'h0004, 16'h0000, "REQ_RESET puc_with_sr_write");
        puc = 0;
        reg_sr_wr = 0;
        inst_dest = 16'h0000;
        wait_clk;
    end
endtask

// Test: REQ_DEST_REGISTER_WRITE
task test_dest_write;
    logic [15:0] test_val;
    begin
        // Test all registers with word and byte writes
        for (int i = 1; i <= 15; i++) begin
            if (i == 2) continue; // Skip status register, tested separately
            
            // Word write
            test_val = 16'h1234 + i;
            write_dest(16'h0001 << i, test_val, 0);
            if (i == 1) begin
                check_reg_src(16'h0001 << i, test_val & 16'hFFFE, "REQ_DEST_REGISTER_WRITE word_write_r1");
            end else begin
                check_reg_src(16'h0001 << i, test_val, "REQ_DEST_REGISTER_WRITE word_write");
            end
            
            // Byte write
            test_val = 16'hAB00 + i;
            write_dest(16'h0001 << i, test_val, 1);
            if (i == 1) begin
                check_reg_src(16'h0001 << i, (test_val & 16'h00FF) & 16'hFFFE, "REQ_DEST_REGISTER_WRITE byte_write_r1");
            end else begin
                check_reg_src(16'h0001 << i, test_val & 16'h00FF, "REQ_DEST_REGISTER_WRITE byte_write");
            end
        end
        
        // byte_write_nonzero_upper_byte
        write_dest(16'h0008, 16'hFF55, 1);
        check_reg_src(16'h0008, 16'h0055, "REQ_DEST_REGISTER_WRITE byte_write_nonzero_upper_byte");
        
        // odd_stack_pointer_destination
        write_dest(16'h0002, 16'hFFFF, 0);
        check_reg_src(16'h0002, 16'hFFFE, "REQ_DEST_REGISTER_WRITE odd_stack_pointer_destination");
    end
endtask

// Test: REQ_STACK_POINTER_WRITE
task test_sp_write;
    begin
        // sp_write_active
        write_sp(16'h1234);
        check_reg_src(16'h0002, 16'h1234, "REQ_STACK_POINTER_WRITE sp_write_active");
        
        // sp_write_odd_value
        write_sp(16'h1235);
        check_reg_src(16'h0002, 16'h1234, "REQ_STACK_POINTER_WRITE sp_write_odd_value");
        
        // sp_write_with_increment
        @(negedge mclk);
        inst_src = 16'h0002;
        reg_incr = 1;
        reg_sp_wr = 1;
        reg_sp_val = 16'h2000;
        wait_clk;
        reg_incr = 0;
        reg_sp_wr = 0;
        inst_src = 16'h0000;
        check_reg_src(16'h0002, 16'h2000, "REQ_STACK_POINTER_WRITE sp_write_with_increment");
        
        // destination_write_priority
        write_dest(16'h0002, 16'h3001, 0);
        check_reg_src(16'h0002, 16'h3000, "REQ_STACK_POINTER_WRITE destination_write_priority");
    end
endtask

// Test: REQ_REGISTER_INCREMENT
task test_increment;
    logic [15:0] test_val;
    begin
        // Test all registers
        for (int i = 1; i <= 15; i++) begin
            if (i == 2) continue; // Skip status register
            
            // Word increment
            test_val = 16'h1000 + i;
            write_dest(16'h0001 << i, test_val, 0);
            incr_src(16'h0001 << i, 0);
            if (i == 1) begin
                check_reg_src(16'h0001 << i, (test_val + 2) & 16'hFFFE, "REQ_REGISTER_INCREMENT word_increment_r1");
            end else begin
                check_reg_src(16'h0001 << i, test_val + 2, "REQ_REGISTER_INCREMENT word_increment");
            end
            
            // Byte increment
            test_val = 16'h00F0 + i;
            write_dest(16'h0001 << i, test_val, 0);
            incr_src(16'h0001 << i, 1);
            if (i == 1) begin
                check_reg_src(16'h0001 << i, (test_val + 1) & 16'hFFFE, "REQ_REGISTER_INCREMENT byte_increment_r1");
            end else begin
                check_reg_src(16'h0001 << i, test_val + 1, "REQ_REGISTER_INCREMENT byte_increment");
            end
        end
        
        // word_increment_wraparound
        write_dest(16'h0008, 16'hFFFE, 0);
        incr_src(16'h0008, 0);
        check_reg_src(16'h0008, 16'h0000, "REQ_REGISTER_INCREMENT word_increment_wraparound");
        
        // byte_increment_wraparound
        write_dest(16'h0008, 16'h00FF, 0);
        incr_src(16'h0008, 1);
        check_reg_src(16'h0008, 16'h0000, "REQ_REGISTER_INCREMENT byte_increment_wraparound");
        
        // increment_with_sr_clr
        write_dest(16'h0008, 16'h0005, 0);
        @(negedge mclk);
        inst_src = 16'h0008;
        reg_incr = 1;
        reg_sr_clr = 1;
        wait_clk;
        reg_incr = 0;
        reg_sr_clr = 0;
        inst_src = 16'h0000;
        check_reg_src(16'h0008, 16'h0007, "REQ_REGISTER_INCREMENT increment_with_sr_clr");
    end
endtask

// Test: REQ_STATUS_REGISTER_UPDATE
task test_sr_update;
    begin
        // sr_clear_active
        write_sr(16'h00FF);
        clear_sr;
        check_reg_src(16'h0004, 16'h0000, "REQ_STATUS_REGISTER_UPDATE sr_clear_active");
        
        // sr_write_update
        write_sr(16'h00AA);
        check_reg_src(16'h0004, 16'h00AA, "REQ_STATUS_REGISTER_UPDATE sr_write_update");
        
        // sr_retain_flags
        write_sr(16'h000F);
        @(negedge mclk);
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        wait_clk;
        check_reg_src(16'h0004, 16'h000F, "REQ_STATUS_REGISTER_UPDATE sr_retain_flags");
        
        // alu_flag_0_write_0
        write_sr(16'h0001);
        @(negedge mclk);
        alu_stat = 4'h0;
        alu_stat_wr = 4'h1;
        wait_clk;
        check_reg_src(16'h0004, 16'h0000, "REQ_STATUS_REGISTER_UPDATE alu_flag_0_write_0");
        
        // alu_flag_0_write_1
        @(negedge mclk);
        alu_stat = 4'h1;
        alu_stat_wr = 4'h1;
        wait_clk;
        check_reg_src(16'h0004, 16'h0001, "REQ_STATUS_REGISTER_UPDATE alu_flag_0_write_1");
        
        // alu_flag_1_write_0
        write_sr(16'h0002);
        @(negedge mclk);
        alu_stat = 4'h0;
        alu_stat_wr = 4'h2;
        wait_clk;
        check_reg_src(16'h0004, 16'h0000, "REQ_STATUS_REGISTER_UPDATE alu_flag_1_write_0");
        
        // alu_flag_1_write_1
        @(negedge mclk);
        alu_stat = 4'h2;
        alu_stat_wr = 4'h2;
        wait_clk;
        check_reg_src(16'h0004, 16'h0002, "REQ_STATUS_REGISTER_UPDATE alu_flag_1_write_1");
        
        // alu_flag_2_write_0
        write_sr(16'h0004);
        @(negedge mclk);
        alu_stat = 4'h0;
        alu_stat_wr = 4'h4;
        wait_clk;
        check_reg_src(16'h0004, 16'h0000, "REQ_STATUS_REGISTER_UPDATE alu_flag_2_write_0");
        
        // alu_flag_2_write_1
        @(negedge mclk);
        alu_stat = 4'h4;
        alu_stat_wr = 4'h4;
        wait_clk;
        check_reg_src(16'h0004, 16'h0004, "REQ_STATUS_REGISTER_UPDATE alu_flag_2_write_1");
        
        // alu_flag_3_write_0
        write_sr(16'h0008);
        @(negedge mclk);
        alu_stat = 4'h0;
        alu_stat_wr = 4'h8;
        wait_clk;
        check_reg_src(16'h0004, 16'h0000, "REQ_STATUS_REGISTER_UPDATE alu_flag_3_write_0");
        
        // alu_flag_3_write_1
        @(negedge mclk);
        alu_stat = 4'h8;
        alu_stat_wr = 4'h8;
        wait_clk;
        check_reg_src(16'h0004, 16'h0008, "REQ_STATUS_REGISTER_UPDATE alu_flag_3_write_1");
        
        // alu_priority_over_sr_write
        @(negedge mclk);
        reg_dest_wr = 1;
        reg_sr_wr = 1;
        inst_dest = 16'h0004;
        reg_dest_val = 16'h00FF;
        alu_stat = 4'h0;
        alu_stat_wr = 4'hF;
        wait_clk;
        reg_dest_wr = 0;
        reg_sr_wr = 0;
        inst_dest = 16'h0000;
        check_reg_src(16'h0004, 16'h0000, "REQ_STATUS_REGISTER_UPDATE alu_priority_over_sr_write");
        
        alu_stat_wr = 4'h0;
    end
endtask

// Test: REQ_STATUS_OUTPUTS
task test_status_outputs;
    begin
        // status_flags_output
        write_sr(16'h000F);
        check_output(status, 4'hF, "REQ_STATUS_OUTPUTS status_flags_output");
        
        // gie_output_set
        write_sr(16'h0008);
        check_bit(gie, 1, "REQ_STATUS_OUTPUTS gie_output_set");
        
        // cpuoff_output_set
        write_sr(16'h0010);
        check_bit(cpuoff, 1, "REQ_STATUS_OUTPUTS cpuoff_output_set");
        
        // oscoff_output_set
        write_sr(16'h0020);
        check_bit(oscoff, 1, "REQ_STATUS_OUTPUTS oscoff_output_set");
        
        // scg1_output_set
        write_sr(16'h0080);
        check_bit(scg1, 1, "REQ_STATUS_OUTPUTS scg1_output_set");
        
        // gie_output_clear
        write_sr(16'h0000);
        check_bit(gie, 0, "REQ_STATUS_OUTPUTS gie_output_clear");
        
        // cpuoff_output_clear
        write_sr(16'h0000);
        check_bit(cpuoff, 0, "REQ_STATUS_OUTPUTS cpuoff_output_clear");
        
        // oscoff_output_clear
        write_sr(16'h0000);
        check_bit(oscoff, 0, "REQ_STATUS_OUTPUTS oscoff_output_clear");
        
        // scg1_output_clear
        write_sr(16'h0000);
        check_bit(scg1, 0, "REQ_STATUS_OUTPUTS scg1_output_clear");
        
        // cpuoff_immediate_write
        @(negedge mclk);
        reg_dest_wr = 1;
        reg_sr_wr = 1;
        inst_dest = 16'h0004;
        reg_dest_val = 16'h0010;
        wait_clk;
        check_bit(cpuoff, 1, "REQ_STATUS_OUTPUTS cpuoff_immediate_write");
        reg_dest_wr = 0;
        reg_sr_wr = 0;
        inst_dest = 16'h0000;
    end
endtask

// Test: REQ_SOURCE_READ
task test_source_read;
    logic [15:0] test_val;
    begin
        // read_r0
        pc = 16'hABCD;
        @(negedge mclk);
        inst_src = 16'h0001;
        wait_clk;
        check_output(reg_src, 16'hABCD, "REQ_SOURCE_READ read_r0");
        inst_src = 16'h0000;
        
        // read_r2
        write_sr(16'h00AA);
        @(negedge mclk);
        inst_src = 16'h0004;
        wait_clk;
        check_output(reg_src, 16'h00AA, "REQ_SOURCE_READ read_r2");
        inst_src = 16'h0000;
        
        // read_r15
        write_dest(16'h8000, 16'h1234, 0);
        @(negedge mclk);
        inst_src = 16'h8000;
        wait_clk;
        check_output(reg_src, 16'h1234, "REQ_SOURCE_READ read_r15");
        inst_src = 16'h0000;
        
        // read_with_sr_clr
        write_sr(16'h00FF);
        @(negedge mclk);
        inst_src = 16'h0008;
        reg_sr_clr = 1;
        wait_clk;
        check_output(reg_src, 16'h00FF, "REQ_SOURCE_READ read_with_sr_clr");
        reg_sr_clr = 0;
        inst_src = 16'h0000;
        
        // Read all other registers
        for (int i = 1; i <= 14; i++) begin
            if (i == 2) continue;
            test_val = 16'h2000 + i;
            write_dest(16'h0001 << i, test_val, 0);
            @(negedge mclk);
            inst_src = 16'h0001 << i;
            wait_clk;
            check_output(reg_src, test_val, "REQ_SOURCE_READ read_register");
            inst_src = 16'h0000;
        end
    end
endtask

// Test: REQ_DESTINATION_READ
task test_dest_read;
    logic [15:0] test_val;
    begin
        // read_dest_r0
        pc = 16'h1234;
        @(negedge mclk);
        inst_dest = 16'h0001;
        wait_clk;
        check_output(reg_dest, 16'h1234, "REQ_DESTINATION_READ read_dest_r0");
        inst_dest = 16'h0000;
        
        // read_dest_r2
        write_sr(16'h00AA);
        @(negedge mclk);
        inst_dest = 16'h0004;
        wait_clk;
        check_output(reg_dest, 16'h00AA, "REQ_DESTINATION_READ read_dest_r2");
        inst_dest = 16'h0000;
        
        // read_dest_r15
        write_dest(16'h8000, 16'h5678, 0);
        @(negedge mclk);
        inst_dest = 16'h8000;
        wait_clk;
        check_output(reg_dest, 16'h5678, "REQ_DESTINATION_READ read_dest_r15");
        inst_dest = 16'h0000;
        
        // Read all other registers
        for (int i = 1; i <= 14; i++) begin
            if (i == 2) continue;
            test_val = 16'h3000 + i;
            write_dest(16'h0001 << i, test_val, 0);
            @(negedge mclk);
            inst_dest = 16'h0001 << i;
            wait_clk;
            check_output(reg_dest, test_val, "REQ_DESTINATION_READ read_dest_register");
            inst_dest = 16'h0000;
        end
    end
endtask

// Test: REQ_PC_SWITCH
task test_pc_switch;
    begin
        // pc_write_active
        @(negedge mclk);
        inst_dest = 16'h0001;
        reg_dest_wr = 1;
        reg_dest_val = 16'h1234;
        wait_clk;
        check_output(pc_sw, 16'h1234, "REQ_PC_SWITCH pc_write_active");
        check_bit(pc_sw_wr, 1, "REQ_PC_SWITCH pc_write_active");
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        
        // pc_call_active
        @(negedge mclk);
        reg_pc_call = 1;
        reg_dest_val = 16'h5678;
        wait_clk;
        check_output(pc_sw, 16'h5678, "REQ_PC_SWITCH pc_call_active");
        check_bit(pc_sw_wr, 1, "REQ_PC_SWITCH pc_call_active");
        reg_pc_call = 0;
        
        // pc_write_byte_mode
        @(negedge mclk);
        inst_dest = 16'h0001;
        reg_dest_wr = 1;
        inst_bw = 1;
        reg_dest_val = 16'hFF55;
        wait_clk;
        check_output(pc_sw, 16'h0055, "REQ_PC_SWITCH pc_write_byte_mode");
        check_bit(pc_sw_wr, 1, "REQ_PC_SWITCH pc_write_byte_mode");
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        inst_bw = 0;
        
        // pc_write_word_mode
        @(negedge mclk);
        inst_dest = 16'h0001;
        reg_dest_wr = 1;
        inst_bw = 0;
        reg_dest_val = 16'hABCD;
        wait_clk;
        check_output(pc_sw, 16'hABCD, "REQ_PC_SWITCH pc_write_word_mode");
        check_bit(pc_sw_wr, 1, "REQ_PC_SWITCH pc_write_word_mode");
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
    end
endtask

// Main test sequence
initial begin
    // Initialize all inputs
    puc = 0;
    alu_stat = 4'h0;
    alu_stat_wr = 4'h0;
    inst_bw = 0;
    inst_dest = 16'h0000;
    inst_src = 16'h0000;
    pc = 16'h0000;
    reg_dest_val = 16'h0000;
    reg_dest_wr = 0;
    reg_pc_call = 0;
    reg_sp_val = 16'h0000;
    reg_sp_wr = 0;
    reg_sr_wr = 0;
    reg_sr_clr = 0;
    reg_incr = 0;
    
    // Run tests
    test_reset;
    test_dest_write;
    test_sp_write;
    test_increment;
    test_sr_update;
    test_status_outputs;
    test_source_read;
    test_dest_read;
    test_pc_switch;
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
