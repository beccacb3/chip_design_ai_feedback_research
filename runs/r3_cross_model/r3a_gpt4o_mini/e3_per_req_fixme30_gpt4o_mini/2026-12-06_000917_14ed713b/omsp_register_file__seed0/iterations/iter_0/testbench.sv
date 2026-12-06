`timescale 1ns/1ps

// ===== Requirement Group: REQ_DESTINATION_READ =====
module tb_REQ_DESTINATION_READ;
    reg __req_done = 1'b0;

    // Parameters
    localparam NUM_REGS = 16;
    
    // DUT signals
    logic cpuoff;
    logic gie;
    logic oscoff;
    logic [15:0] pc_sw;
    logic pc_sw_wr;
    logic [15:0] reg_dest;
    logic [15:0] reg_src;
    logic scg1;
    logic [3:0] status;
    logic [3:0] alu_stat;
    logic [3:0] alu_stat_wr;
    logic inst_bw;
    logic [15:0] inst_dest;
    logic [15:0] inst_src;
    logic mclk;
    logic [15:0] pc;
    logic puc;
    logic [15:0] reg_dest_val;
    logic reg_dest_wr;
    logic reg_pc_call;
    logic [15:0] reg_sp_val;
    logic reg_sp_wr;
    logic reg_sr_wr;
    logic reg_sr_clr;
    logic reg_incr;

    // DUT instance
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
        forever #5 mclk = ~mclk; // 100MHz clock
    end

    // Test procedure
    initial begin
        // Reset DUT
        puc = 1;
        #10;
        puc = 0;

        // Initialize registers
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        pc = 16'h0000;
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b0000;
        inst_bw = 0;

        // Test cases for reading destination registers
        test_read_dest(0, 16'h0000); // Read r0
        test_read_dest(2, 16'h0000); // Read r2
        test_read_dest(15, 16'h0000); // Read r15
        test_read_dest(1, 16'h0000); // Read r1
        test_read_dest(3, 16'h0000); // Read r3
        test_read_dest(4, 16'h0000); // Read r4
        test_read_dest(5, 16'h0000); // Read r5
        test_read_dest(6, 16'h0000); // Read r6
        test_read_dest(7, 16'h0000); // Read r7
        test_read_dest(8, 16'h0000); // Read r8
        test_read_dest(9, 16'h0000); // Read r9
        test_read_dest(10, 16'h0000); // Read r10
        test_read_dest(11, 16'h0000); // Read r11
        test_read_dest(12, 16'h0000); // Read r12
        test_read_dest(13, 16'h0000); // Read r13
        test_read_dest(14, 16'h0000); // Read r14

        // If all tests pass
        $display("PASS: [REQ_DESTINATION_READ]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test reading destination registers
    task test_read_dest(input int reg_index, input logic [15:0] expected_value);
        logic [15:0] inst_dest_temp;
        begin
            // Set the instruction destination
            inst_dest_temp = 16'b1 << reg_index; // One-hot encoding
            inst_dest = inst_dest_temp;

            // Write to the register to set expected value
            reg_dest_val = expected_value;
            reg_dest_wr = 1;
            #10; // Wait for the write to settle
            reg_dest_wr = 0;

            // Read back the value
            #10; // Wait for the read to settle
            if (reg_dest !== expected_value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DESTINATION_READ] Expected reg_dest to be %h, got %h", expected_value, reg_dest); end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_PC_SWITCH =====
module tb_REQ_PC_SWITCH;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT signals
    logic cpuoff;
    logic gie;
    logic oscoff;
    logic [15:0] pc_sw;
    logic pc_sw_wr;
    logic [15:0] reg_dest;
    logic [15:0] reg_src;
    logic scg1;
    logic [3:0] status;
    logic [3:0] alu_stat;
    logic [3:0] alu_stat_wr;
    logic inst_bw;
    logic [15:0] inst_dest;
    logic [15:0] inst_src;
    logic mclk;
    logic [15:0] pc;
    logic puc;
    logic [15:0] reg_dest_val;
    logic reg_dest_wr;
    logic reg_pc_call;
    logic [15:0] reg_sp_val;
    logic reg_sp_wr;
    logic reg_sr_wr;
    logic reg_sr_clr;
    logic reg_incr;

    // Instantiate the DUT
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
        forever #(CLK_PERIOD / 2) mclk = ~mclk;
    end

    // Test procedure
    initial begin
        // Reset DUT
        puc = 1;
        #CLK_PERIOD;
        puc = 0;

        // Test scenarios
        test_pc_write_active();
        test_pc_call_active();
        test_pc_write_byte_mode();
        test_pc_write_word_mode();

        // If all tests pass
        $display("PASS: [REQ_PC_SWITCH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test PC write active
    task test_pc_write_active();
        reg_dest_val = 16'h1234; // Value to write
        inst_dest = 16'h0001; // r0 (PC)
        reg_dest_wr = 1;
        inst_bw = 0; // Word mode
        #CLK_PERIOD;

        // Check outputs
        if (pc_sw != reg_dest_val) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw should match reg_dest_val on PC write active"); end
        if (!pc_sw_wr) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr should be asserted on PC write active"); end

        // Reset write enable
        reg_dest_wr = 0;
    endtask

    // Task to test PC call active
    task test_pc_call_active();
        reg_dest_val = 16'h5678; // Value to write
        inst_dest = 16'h0001; // r0 (PC)
        reg_pc_call = 1; // Indicate CALL instruction
        reg_dest_wr = 1;
        #CLK_PERIOD;

        // Check outputs
        if (pc_sw != reg_dest_val) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw should match reg_dest_val on PC call active"); end
        if (!pc_sw_wr) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr should be asserted on PC call active"); end

        // Reset write enable
        reg_dest_wr = 0;
        reg_pc_call = 0;
    endtask

    // Task to test PC write in byte mode
    task test_pc_write_byte_mode();
        reg_dest_val = 16'hABCD; // Value to write
        inst_dest = 16'h0001; // r0 (PC)
        reg_dest_wr = 1;
        inst_bw = 1; // Byte mode
        #CLK_PERIOD;

        // Check outputs
        if (pc_sw != {8'h00, reg_dest_val[7:0]}) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw should match lower byte of reg_dest_val in byte mode"); end
        if (!pc_sw_wr) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr should be asserted on PC write in byte mode"); end

        // Reset write enable
        reg_dest_wr = 0;
    endtask

    // Task to test PC write in word mode
    task test_pc_write_word_mode();
        reg_dest_val = 16'hDEAD; // Value to write
        inst_dest = 16'h0001; // r0 (PC)
        reg_dest_wr = 1;
        inst_bw = 0; // Word mode
        #CLK_PERIOD;

        // Check outputs
        if (pc_sw != reg_dest_val) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw should match reg_dest_val in word mode"); end
        if (!pc_sw_wr) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr should be asserted on PC write in word mode"); end

        // Reset write enable
        reg_dest_wr = 0;
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module omsp_register_file_combined_tb;
    tb_REQ_DESTINATION_READ u_REQ_DESTINATION_READ();
    tb_REQ_PC_SWITCH u_REQ_PC_SWITCH();

    initial begin
        wait (u_REQ_DESTINATION_READ.__req_done && u_REQ_PC_SWITCH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
