`timescale 1ns/1ps

// ===== Requirement Group: REQ_DEST_REGISTER_WRITE =====
module tb_REQ_DEST_REGISTER_WRITE;
    reg __req_done = 1'b0;
    // DUT signals
    logic        cpuoff, gie, oscoff, pc_sw_wr, scg1;
    logic [15:0] pc_sw, reg_dest, reg_src;
    logic [3:0]  status;
    logic [3:0]  alu_stat;
    logic [3:0]  alu_stat_wr;
    logic        inst_bw;
    logic [15:0] inst_dest;
    logic [15:0] inst_src;
    logic        mclk;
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
    initial mclk = 0;
    always #5 mclk = ~mclk;

    // Test control
    int test_count;

    // Task to reset DUT
    task reset_dut();
        puc = 1;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        inst_bw = 0;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        reg_pc_call = 0;
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        pc = 16'h0000;
        @(posedge mclk);
        #1;
        puc = 0;
        @(posedge mclk);
        #1;
    endtask

    // Task to write to a register
    task write_register(input [15:0] dest_sel, input [15:0] value, input bw);
        @(negedge mclk);
        inst_dest = dest_sel;
        reg_dest_val = value;
        reg_dest_wr = 1;
        inst_bw = bw;
        @(posedge mclk);
        #1;
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        inst_bw = 0;
    endtask

    // Task to read a register
    task read_register(input [15:0] src_sel, output [15:0] value);
        @(negedge mclk);
        inst_src = src_sel;
        @(posedge mclk);
        #1;
        value = reg_src;
        inst_src = 16'h0000;
    endtask

    // Task to check a register value
    task check_register(input [15:0] src_sel, input [15:0] expected, input string reg_name);
        logic [15:0] actual;
        read_register(src_sel, actual);
        if (actual !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] %s mismatch: expected %04h, got %04h", reg_name, expected, actual); end
        end
    endtask

    // Task to test word write
    task test_word_write(input [15:0] dest_sel, input [15:0] value, input string reg_name);
        logic [15:0] expected;
        expected = value;
        // Mask bit 0 for stack pointer (r1)
        if (dest_sel == 16'h0002) begin
            expected = expected & 16'hFFFE;
        end
        write_register(dest_sel, value, 0);
        check_register(dest_sel, expected, reg_name);
        test_count++;
    endtask

    // Task to test byte write
    task test_byte_write(input [15:0] dest_sel, input [15:0] value, input string reg_name);
        logic [15:0] expected;
        expected = {8'h00, value[7:0]};
        // Mask bit 0 for stack pointer (r1)
        if (dest_sel == 16'h0002) begin
            expected = expected & 16'hFFFE;
        end
        write_register(dest_sel, value, 1);
        check_register(dest_sel, expected, reg_name);
        test_count++;
    endtask

    // Main test sequence
    initial begin
        test_count = 0;
        reset_dut();

        // Test word writes to all general-purpose registers (r1, r3-r15)
        // Note: r2 is the status register and is not tested via reg_dest_wr
        test_word_write(16'h0002, 16'h1234, "r1");
        test_word_write(16'h0008, 16'h9ABC, "r3");
        test_word_write(16'h0010, 16'hDEF0, "r4");
        test_word_write(16'h0020, 16'h1111, "r5");
        test_word_write(16'h0040, 16'h2222, "r6");
        test_word_write(16'h0080, 16'h3333, "r7");
        test_word_write(16'h0100, 16'h4444, "r8");
        test_word_write(16'h0200, 16'h5555, "r9");
        test_word_write(16'h0400, 16'h6666, "r10");
        test_word_write(16'h0800, 16'h7777, "r11");
        test_word_write(16'h1000, 16'h8888, "r12");
        test_word_write(16'h2000, 16'h9999, "r13");
        test_word_write(16'h4000, 16'hAAAA, "r14");
        test_word_write(16'h8000, 16'hBBBB, "r15");

        // Test byte writes to all general-purpose registers (r1, r3-r15)
        test_byte_write(16'h0002, 16'h12CD, "r1_byte");
        test_byte_write(16'h0008, 16'h5612, "r3_byte");
        test_byte_write(16'h0010, 16'h7834, "r4_byte");
        test_byte_write(16'h0020, 16'h9A56, "r5_byte");
        test_byte_write(16'h0040, 16'hBC78, "r6_byte");
        test_byte_write(16'h0080, 16'hDE9A, "r7_byte");
        test_byte_write(16'h0100, 16'hF0BC, "r8_byte");
        test_byte_write(16'h0200, 16'h11DE, "r9_byte");
        test_byte_write(16'h0400, 16'h22F0, "r10_byte");
        test_byte_write(16'h0800, 16'h3311, "r11_byte");
        test_byte_write(16'h1000, 16'h4422, "r12_byte");
        test_byte_write(16'h2000, 16'h5533, "r13_byte");
        test_byte_write(16'h4000, 16'h6644, "r14_byte");
        test_byte_write(16'h8000, 16'h7755, "r15_byte");

        // Test byte write with nonzero upper byte
        write_register(16'h0008, 16'hABCD, 1);
        check_register(16'h0008, 16'h00CD, "r3_nonzero_upper");
        test_count++;

        // Test odd stack pointer destination (bit 0 should be masked)
        write_register(16'h0002, 16'h1235, 0);
        check_register(16'h0002, 16'h1234, "r1_odd_sp");
        test_count++;

        // Test byte write to stack pointer with odd value
        write_register(16'h0002, 16'h12CD, 1);
        check_register(16'h0002, 16'h00CC, "r1_byte_odd_sp");
        test_count++;

        $display("PASS: [REQ_DEST_REGISTER_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_STACK_POINTER_WRITE =====
module tb_REQ_STACK_POINTER_WRITE;
    reg __req_done = 1'b0;
    // DUT signals
    logic        cpuoff;
    logic        gie;
    logic        oscoff;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest;
    logic [15:0] reg_src;
    logic        scg1;
    logic  [3:0] status;
    
    logic  [3:0] alu_stat;
    logic  [3:0] alu_stat_wr;
    logic        inst_bw;
    logic [15:0] inst_dest;
    logic [15:0] inst_src;
    logic        mclk;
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
    initial begin
        mclk = 0;
        forever #5 mclk = ~mclk;
    end
    
    // Test variables
    logic [15:0] expected_sp;
    
    // Task to reset DUT
    task reset_dut();
        puc = 1;
        alu_stat = 4'b0;
        alu_stat_wr = 4'b0;
        inst_bw = 0;
        inst_dest = 16'b0;
        inst_src = 16'b0;
        pc = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        @(negedge mclk);
        puc = 0;
        @(negedge mclk);
    endtask
    
    // Task to apply SP write
    task apply_sp_write(input [15:0] sp_val, input logic incr_en);
        @(negedge mclk);
        reg_sp_val = sp_val;
        reg_sp_wr = 1;
        reg_incr = incr_en;
        if (incr_en) begin
            inst_src = 16'h0002; // R1 (SP)
            inst_bw = 0; // word increment
        end
        @(negedge mclk);
        reg_sp_wr = 0;
        reg_incr = 0;
        inst_src = 16'b0;
    endtask
    
    // Task to check SP value by reading through reg_src
    task check_sp(input [15:0] expected, input string scenario);
        @(negedge mclk);
        inst_src = 16'h0002; // Select R1 (SP)
        #1; // Allow combinational logic to settle
        if (reg_src !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] %s: SP mismatch. Expected %04h, got %04h", scenario, expected, reg_src); end
        end
        inst_src = 16'b0;
    endtask
    
    // Task to perform destination write to SP
    task apply_dest_write(input [15:0] dest_val);
        @(negedge mclk);
        reg_dest_val = dest_val;
        reg_dest_wr = 1;
        inst_dest = 16'h0002; // R1 (SP)
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'b0;
    endtask
    
    // Test 1: sp_write_active - basic SP write
    task test_sp_write_active();
        reset_dut();
        expected_sp = 16'h1234;
        apply_sp_write(16'h1234, 0);
        check_sp(expected_sp, "sp_write_active");
        $display("  sp_write_active: PASS");
    endtask
    
    // Test 2: sp_write_odd_value - odd value gets bit 0 masked
    task test_sp_write_odd_value();
        reset_dut();
        expected_sp = 16'h1235 & 16'hFFFE; // Mask bit 0
        apply_sp_write(16'h1235, 0);
        check_sp(expected_sp, "sp_write_odd_value");
        $display("  sp_write_odd_value: PASS");
    endtask
    
    // Test 3: sp_write_with_increment - SP write takes priority over increment
    task test_sp_write_with_increment();
        reset_dut();
        // First set SP to known value
        expected_sp = 16'h1000;
        apply_sp_write(16'h1000, 0);
        check_sp(expected_sp, "sp_write_with_increment setup");
        
        // Now write with increment enabled - SP write should take priority
        expected_sp = 16'h2000;
        apply_sp_write(16'h2000, 1);
        check_sp(expected_sp, "sp_write_with_increment");
        $display("  sp_write_with_increment: PASS");
    endtask
    
    // Test 4: destination_write_priority - dest write takes priority over SP write
    task test_destination_write_priority();
        reset_dut();
        // First set SP to known value
        expected_sp = 16'h3000;
        apply_sp_write(16'h3000, 0);
        check_sp(expected_sp, "destination_write_priority setup");
        
        // Now apply both SP write and dest write - dest should win
        // Use even value to avoid SP masking confusion
        expected_sp = 16'hABCC;
        @(negedge mclk);
        reg_sp_val = 16'h4000;
        reg_sp_wr = 1;
        reg_dest_val = 16'hABCC;
        reg_dest_wr = 1;
        inst_dest = 16'h0002; // R1 (SP)
        @(negedge mclk);
        reg_sp_wr = 0;
        reg_dest_wr = 0;
        inst_dest = 16'b0;
        check_sp(expected_sp, "destination_write_priority");
        $display("  destination_write_priority: PASS");
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_STACK_POINTER_WRITE tests...");
        
        test_sp_write_active();
        
        test_sp_write_odd_value();
        
        test_sp_write_with_increment();
        
        test_destination_write_priority();
        
        $display("PASS: [REQ_STACK_POINTER_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_STATUS_OUTPUTS =====
module tb_REQ_STATUS_OUTPUTS;
    reg __req_done = 1'b0;
    // DUT signals
    logic        cpuoff, gie, oscoff, scg1;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest, reg_src;
    logic  [3:0] status;
    
    // Inputs
    logic  [3:0] alu_stat;
    logic  [3:0] alu_stat_wr;
    logic        inst_bw;
    logic [15:0] inst_dest;
    logic [15:0] inst_src;
    logic        mclk;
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
    
    // Clock generation
    initial mclk = 0;
    always #5 mclk = ~mclk;
    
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
    
    // Testbench local variables
    logic [15:0] expected_r2;
    
    // Helper task to apply reset
    task apply_reset();
        puc = 1;
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b0000;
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
        @(negedge mclk);
        puc = 0;
        @(negedge mclk);
        expected_r2 = 16'h0000;
    endtask
    
    // Task to write to status register (r2) via reg_dest_wr
    task write_r2(input [15:0] value);
        @(negedge mclk);
        inst_dest = 16'h0004; // r2
        reg_dest_val = value;
        reg_dest_wr = 1;
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        expected_r2 = value;
        @(negedge mclk);
    endtask
    
    // Task to write to status register via reg_sr_wr
    task write_sr(input [15:0] value);
        @(negedge mclk);
        reg_sr_wr = 1;
        reg_dest_val = value;
        @(negedge mclk);
        reg_sr_wr = 0;
        expected_r2 = value;
        @(negedge mclk);
    endtask
    
    // Task to check status outputs
    task check_status_outputs(input string test_name);
        logic [3:0] expected_status;
        logic exp_gie, exp_cpuoff, exp_oscoff, exp_scg1;
        
        expected_status[3] = expected_r2[8]; // V
        expected_status[2] = expected_r2[2]; // N
        expected_status[1] = expected_r2[1]; // Z
        expected_status[0] = expected_r2[0]; // C
        exp_gie = expected_r2[3];
        exp_cpuoff = expected_r2[4];
        exp_oscoff = expected_r2[5];
        exp_scg1 = expected_r2[7];
        
        @(negedge mclk);
        if (status !== expected_status) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] %s: status mismatch. Expected %04b, got %04b", 
                   test_name, expected_status, status); end
        end
        if (gie !== exp_gie) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] %s: gie mismatch. Expected %b, got %b", 
                   test_name, exp_gie, gie); end
        end
        if (cpuoff !== exp_cpuoff) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] %s: cpuoff mismatch. Expected %b, got %b", 
                   test_name, exp_cpuoff, cpuoff); end
        end
        if (oscoff !== exp_oscoff) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] %s: oscoff mismatch. Expected %b, got %b", 
                   test_name, exp_oscoff, oscoff); end
        end
        if (scg1 !== exp_scg1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] %s: scg1 mismatch. Expected %b, got %b", 
                   test_name, exp_scg1, scg1); end
        end
    endtask
    
    // Test 1: status_flags_output
    task test_status_flags_output();
        // Set all status flags via ALU status write
        // V->bit8, N->bit2, Z->bit1, C->bit0
        @(negedge mclk);
        alu_stat = 4'b1111; // V=1, N=1, Z=1, C=1
        alu_stat_wr = 4'b1111;
        reg_sr_wr = 1;
        reg_dest_val = 16'h0000; // Clear other bits
        @(negedge mclk);
        reg_sr_wr = 0;
        alu_stat_wr = 4'b0000;
        expected_r2[0] = 1; // C
        expected_r2[1] = 1; // Z
        expected_r2[2] = 1; // N
        expected_r2[8] = 1; // V
        @(negedge mclk);
        check_status_outputs("status_flags_output");
        
        // Clear flags
        @(negedge mclk);
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b1111;
        reg_sr_wr = 1;
        reg_dest_val = 16'h0000;
        @(negedge mclk);
        reg_sr_wr = 0;
        alu_stat_wr = 4'b0000;
        expected_r2[0] = 0; // C
        expected_r2[1] = 0; // Z
        expected_r2[2] = 0; // N
        expected_r2[8] = 0; // V
        @(negedge mclk);
        check_status_outputs("status_flags_output_clear");
    endtask
    
    // Test 2: gie_output_set
    task test_gie_output_set();
        write_r2(16'h0008); // Set GIE bit (bit 3)
        check_status_outputs("gie_output_set");
    endtask
    
    // Test 3: cpuoff_output_set
    task test_cpuoff_output_set();
        write_r2(16'h0010); // Set CPUOFF bit (bit 4)
        check_status_outputs("cpuoff_output_set");
    endtask
    
    // Test 4: oscoff_output_set
    task test_oscoff_output_set();
        write_r2(16'h0020); // Set OSCOFF bit (bit 5)
        check_status_outputs("oscoff_output_set");
    endtask
    
    // Test 5: scg1_output_set
    task test_scg1_output_set();
        write_r2(16'h0080); // Set SCG1 bit (bit 7)
        check_status_outputs("scg1_output_set");
    endtask
    
    // Test 6: gie_output_clear
    task test_gie_output_clear();
        write_r2(16'h0008); // Set GIE
        check_status_outputs("gie_output_set_preclear");
        write_r2(16'h0000); // Clear GIE
        check_status_outputs("gie_output_clear");
    endtask
    
    // Test 7: cpuoff_output_clear
    task test_cpuoff_output_clear();
        write_r2(16'h0010); // Set CPUOFF
        check_status_outputs("cpuoff_output_set_preclear");
        write_r2(16'h0000); // Clear CPUOFF
        check_status_outputs("cpuoff_output_clear");
    endtask
    
    // Test 8: oscoff_output_clear
    task test_oscoff_output_clear();
        write_r2(16'h0020); // Set OSCOFF
        check_status_outputs("oscoff_output_set_preclear");
        write_r2(16'h0000); // Clear OSCOFF
        check_status_outputs("oscoff_output_clear");
    endtask
    
    // Test 9: scg1_output_clear
    task test_scg1_output_clear();
        write_r2(16'h0080); // Set SCG1
        check_status_outputs("scg1_output_set_preclear");
        write_r2(16'h0000); // Clear SCG1
        check_status_outputs("scg1_output_clear");
    endtask
    
    // Test 10: cpuoff_immediate_write
    task test_cpuoff_immediate_write();
        // Test that cpuoff reflects combinational next value when r2_wr is active
        @(negedge mclk);
        reg_sr_wr = 1;
        reg_dest_val = 16'h0010; // Set CPUOFF
        @(negedge mclk);
        // Check cpuoff immediately (combinational)
        if (cpuoff !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff_immediate_write: cpuoff not set immediately"); end
        end
        reg_sr_wr = 0;
        expected_r2 = 16'h0010;
        @(negedge mclk);
        check_status_outputs("cpuoff_immediate_write");
        
        // Test clearing
        @(negedge mclk);
        reg_sr_wr = 1;
        reg_dest_val = 16'h0000; // Clear CPUOFF
        @(negedge mclk);
        if (cpuoff !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff_immediate_write: cpuoff not cleared immediately"); end
        end
        reg_sr_wr = 0;
        expected_r2 = 16'h0000;
        @(negedge mclk);
        check_status_outputs("cpuoff_immediate_write_clear");
    endtask
    
    // Main test sequence
    initial begin
        apply_reset();
        
        // Test 1: status_flags_output
        test_status_flags_output();
        
        // Test 2: gie_output_set
        test_gie_output_set();
        
        // Test 3: cpuoff_output_set
        test_cpuoff_output_set();
        
        // Test 4: oscoff_output_set
        test_oscoff_output_set();
        
        // Test 5: scg1_output_set
        test_scg1_output_set();
        
        // Test 6: gie_output_clear
        test_gie_output_clear();
        
        // Test 7: cpuoff_output_clear
        test_cpuoff_output_clear();
        
        // Test 8: oscoff_output_clear
        test_oscoff_output_clear();
        
        // Test 9: scg1_output_clear
        test_scg1_output_clear();
        
        // Test 10: cpuoff_immediate_write
        test_cpuoff_immediate_write();
        
        $display("PASS: [REQ_STATUS_OUTPUTS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] Simulation timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_PC_SWITCH =====
module tb_REQ_PC_SWITCH;
    reg __req_done = 1'b0;
    // DUT signals
    logic        cpuoff;
    logic        gie;
    logic        oscoff;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest;
    logic [15:0] reg_src;
    logic        scg1;
    logic  [3:0] status;
    
    logic  [3:0] alu_stat;
    logic  [3:0] alu_stat_wr;
    logic        inst_bw;
    logic [15:0] inst_dest;
    logic [15:0] inst_src;
    logic        mclk;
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
    initial begin
        mclk = 0;
        forever #5 mclk = ~mclk;
    end
    
    // Testbench control
    initial begin
        // Initialize all inputs
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        inst_bw = 0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        pc = 16'h0000;
        puc = 1;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        
        // Reset
        @(negedge mclk);
        puc = 0;
        @(negedge mclk);
        
        // Test 1: pc_write_active - Write to PC (r0) with reg_dest_wr
        @(negedge mclk);
        inst_dest = 16'h0001; // r0
        reg_dest_val = 16'h1234;
        reg_dest_wr = 1;
        inst_bw = 0; // word mode
        @(negedge mclk);
        if (pc_sw_wr !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr not asserted for PC write"); end
        if (pc_sw !== 16'h1234) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw incorrect for PC write, expected 0x1234, got 0x%04h", pc_sw); end
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        
        // Test 2: pc_call_active - CALL instruction
        @(negedge mclk);
        reg_pc_call = 1;
        reg_dest_val = 16'h5678;
        @(negedge mclk);
        if (pc_sw_wr !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr not asserted for CALL"); end
        if (pc_sw !== 16'h5678) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw incorrect for CALL, expected 0x5678, got 0x%04h", pc_sw); end
        @(negedge mclk);
        reg_pc_call = 0;
        
        // Test 3: pc_write_byte_mode - Byte write to PC
        @(negedge mclk);
        inst_dest = 16'h0001; // r0
        reg_dest_val = 16'h00AB;
        reg_dest_wr = 1;
        inst_bw = 1; // byte mode
        @(negedge mclk);
        if (pc_sw_wr !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr not asserted for byte PC write"); end
        if (pc_sw !== 16'h00AB) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw incorrect for byte PC write, expected 0x00AB, got 0x%04h", pc_sw); end
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_bw = 0;
        inst_dest = 16'h0000;
        
        // Test 4: pc_write_word_mode - Word write to PC
        @(negedge mclk);
        inst_dest = 16'h0001; // r0
        reg_dest_val = 16'hABCD;
        reg_dest_wr = 1;
        inst_bw = 0; // word mode
        @(negedge mclk);
        if (pc_sw_wr !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr not asserted for word PC write"); end
        if (pc_sw !== 16'hABCD) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw incorrect for word PC write, expected 0xABCD, got 0x%04h", pc_sw); end
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        
        // Test 5: No pc_sw_wr when writing to non-PC register
        @(negedge mclk);
        inst_dest = 16'h0002; // r1
        reg_dest_val = 16'h1111;
        reg_dest_wr = 1;
        @(negedge mclk);
        if (pc_sw_wr !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr asserted for non-PC write"); end
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        
        // Test 6: No pc_sw_wr when no write and no call
        @(negedge mclk);
        reg_dest_wr = 0;
        reg_pc_call = 0;
        @(negedge mclk);
        if (pc_sw_wr !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr asserted without write or call"); end
        
        // Test 7: pc_sw reflects reg_dest_val_in in byte mode with upper bits
        @(negedge mclk);
        inst_dest = 16'h0001; // r0
        reg_dest_val = 16'hFFAB;
        reg_dest_wr = 1;
        inst_bw = 1; // byte mode
        @(negedge mclk);
        if (pc_sw !== 16'h00AB) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw not zero-extended in byte mode, expected 0x00AB, got 0x%04h", pc_sw); end
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_bw = 0;
        inst_dest = 16'h0000;
        
        // Test 8: pc_sw_wr with reg_pc_call even without reg_dest_wr
        @(negedge mclk);
        reg_pc_call = 1;
        reg_dest_wr = 0;
        reg_dest_val = 16'hDEAD;
        @(negedge mclk);
        if (pc_sw_wr !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr not asserted for CALL without reg_dest_wr"); end
        if (pc_sw !== 16'hDEAD) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw incorrect for CALL without reg_dest_wr, expected 0xDEAD, got 0x%04h", pc_sw); end
        @(negedge mclk);
        reg_pc_call = 0;
        
        // Test 9: pc_sw_wr not asserted when reg_dest_wr=0 and reg_pc_call=0
        @(negedge mclk);
        reg_dest_wr = 0;
        reg_pc_call = 0;
        inst_dest = 16'h0001;
        @(negedge mclk);
        if (pc_sw_wr !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr asserted with no write enable and no call"); end
        
        // Test 10: pc_sw_wr not asserted when writing to PC but reg_dest_wr=0
        @(negedge mclk);
        inst_dest = 16'h0001;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        @(negedge mclk);
        if (pc_sw_wr !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr asserted for PC without write enable"); end
        
        $display("PASS: [REQ_PC_SWITCH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module omsp_register_file_combined_tb;
    tb_REQ_DEST_REGISTER_WRITE u_REQ_DEST_REGISTER_WRITE();
    tb_REQ_STACK_POINTER_WRITE u_REQ_STACK_POINTER_WRITE();
    tb_REQ_STATUS_OUTPUTS u_REQ_STATUS_OUTPUTS();
    tb_REQ_PC_SWITCH u_REQ_PC_SWITCH();

    initial begin
        wait (u_REQ_DEST_REGISTER_WRITE.__req_done && u_REQ_STACK_POINTER_WRITE.__req_done && u_REQ_STATUS_OUTPUTS.__req_done && u_REQ_PC_SWITCH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
