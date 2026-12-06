`timescale 1ns/1ps

// ===== Requirement Group: REQ_STATUS_REGISTER_UPDATE =====
module tb_REQ_STATUS_REGISTER_UPDATE;
    reg __req_done = 1'b0;

    // DUT signals
    logic cpuoff;
    logic gie;
    logic oscoff;
    logic pc_sw_wr;
    logic [15:0] pc_sw;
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
        forever #5 mclk = ~mclk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        puc = 1; // Assert reset
        #10;
        puc = 0; // Deassert reset
        #10;

        // Test scenarios
        test_sr_clear_active();
        test_sr_write_update();
        test_sr_retain_flags();
        test_alu_flag_write();
        test_alu_priority_over_sr_write();

        $display("PASS: [REQ_STATUS_REGISTER_UPDATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test status register clear
    task test_sr_clear_active();
        reg_sr_clr = 1;
        #10; // Wait for clock edge
        if (status !== 4'b0000) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] sr_clear_active failed"); end
        reg_sr_clr = 0;
    endtask

    // Task to test status register write update
    task test_sr_write_update();
        reg_dest_val = 16'hA5A5; // Example value
        reg_dest_wr = 1;
        alu_stat_wr = 4'b1111; // Write all flags
        alu_stat = 4'b1010; // Example flags
        #10; // Wait for clock edge
        if (status !== 4'b1010) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] sr_write_update failed"); end
        reg_dest_wr = 0;
        alu_stat_wr = 0;
    endtask

    // Task to test retaining flags
    task test_sr_retain_flags();
        alu_stat = 4'b1100; // Set flags
        alu_stat_wr = 4'b1111; // Enable all writes
        #10; // Wait for clock edge
        if (status !== 4'b1100) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] sr_retain_flags failed"); end
    endtask

    // Task to test ALU flag writes
    task test_alu_flag_write();
        // Test each ALU flag write
        foreach (alu_stat[i]) begin
            alu_stat = 4'b0000; // Clear flags
            alu_stat_wr = 4'b0001 << i; // Enable write for one flag
            #10; // Wait for clock edge
            if (status[i] !== alu_stat[i]) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_%0d_write failed", i); end
        end
    endtask

    // Task to test ALU priority over status register write
    task test_alu_priority_over_sr_write();
        reg_dest_val = 16'hFFFF; // Example value
        reg_dest_wr = 1;
        alu_stat = 4'b1111; // Set flags
        alu_stat_wr = 4'b1111; // Enable all writes
        #10; // Wait for clock edge
        if (status !== 4'b1111) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_priority_over_sr_write failed"); end
        reg_dest_wr = 0;
    endtask

endmodule

// ===== Requirement Group: REQ_PC_SWITCH =====
module tb_REQ_PC_SWITCH;
    reg __req_done = 1'b0;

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
        forever #5 mclk = ~mclk; // 100MHz clock
    end

    // Test procedure
    initial begin
        // Reset DUT
        puc = 1;
        #10;
        puc = 0;

        // Test scenarios
        test_pc_write_active();
        test_pc_call_active();
        test_pc_write_byte_mode();
        test_pc_write_word_mode();

        $display("PASS: [REQ_PC_SWITCH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test PC write active
    task test_pc_write_active();
        reg_dest_val = 16'h1234; // Value to write
        inst_dest = 16'h0001; // r0 (PC)
        reg_dest_wr = 1;
        inst_bw = 0; // Word mode
        #10; // Wait for clock edge
        if (pc_sw != reg_dest_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw should match reg_dest_val on write to PC"); end
        end
        if (!pc_sw_wr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr should be asserted when writing to PC"); end
        end
        reg_dest_wr = 0; // Disable write
    endtask

    // Task to test PC call active
    task test_pc_call_active();
        reg_dest_val = 16'h5678; // Value to write
        inst_dest = 16'h0001; // r0 (PC)
        reg_pc_call = 1; // Indicate CALL instruction
        #10; // Wait for clock edge
        if (pc_sw != reg_dest_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw should match reg_dest_val on CALL instruction"); end
        end
        if (!pc_sw_wr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr should be asserted for CALL instruction"); end
        end
        reg_pc_call = 0; // Reset CALL signal
    endtask

    // Task to test PC write in byte mode
    task test_pc_write_byte_mode();
        reg_dest_val = 16'hABCD; // Value to write
        inst_dest = 16'h0001; // r0 (PC)
        reg_dest_wr = 1;
        inst_bw = 1; // Byte mode
        #10; // Wait for clock edge
        if (pc_sw != {8'h00, reg_dest_val[7:0]}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw should match lower byte of reg_dest_val in byte mode"); end
        end
        if (!pc_sw_wr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr should be asserted when writing to PC in byte mode"); end
        end
        reg_dest_wr = 0; // Disable write
    endtask

    // Task to test PC write in word mode
    task test_pc_write_word_mode();
        reg_dest_val = 16'hDEAD; // Value to write
        inst_dest = 16'h0001; // r0 (PC)
        reg_dest_wr = 1;
        inst_bw = 0; // Word mode
        #10; // Wait for clock edge
        if (pc_sw != reg_dest_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw should match reg_dest_val in word mode"); end
        end
        if (!pc_sw_wr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr should be asserted when writing to PC in word mode"); end
        end
        reg_dest_wr = 0; // Disable write
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module omsp_register_file_combined_tb;
    tb_REQ_STATUS_REGISTER_UPDATE u_REQ_STATUS_REGISTER_UPDATE();
    tb_REQ_PC_SWITCH u_REQ_PC_SWITCH();

    initial begin
        wait (u_REQ_STATUS_REGISTER_UPDATE.__req_done && u_REQ_PC_SWITCH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
