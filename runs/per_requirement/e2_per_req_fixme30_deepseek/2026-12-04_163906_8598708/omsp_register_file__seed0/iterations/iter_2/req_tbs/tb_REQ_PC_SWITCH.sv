module tb_REQ_PC_SWITCH;
    // DUT signals
    logic        cpuoff, gie, oscoff, scg1;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest, reg_src;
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
    initial mclk = 0;
    always #5 mclk = ~mclk;

    // Testbench tasks
    task reset_dut();
        puc = 1;
        alu_stat = 4'b0;
        alu_stat_wr = 4'b0;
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
    endtask

    task check_pc_sw(input logic [15:0] expected_val, input logic expected_wr, input string scenario);
        @(negedge mclk);
        if (pc_sw !== expected_val)
            $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw mismatch. Expected %04h, got %04h", scenario, expected_val, pc_sw);
        if (pc_sw_wr !== expected_wr)
            $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected %b, got %b", scenario, expected_wr, pc_sw_wr);
    endtask

    // Test scenarios
    initial begin
        // Scenario: pc_write_active
        reset_dut();
        inst_dest = 16'h0001; // r0 (PC)
        reg_dest_val = 16'h1234;
        reg_dest_wr = 1;
        reg_pc_call = 0;
        inst_bw = 0; // word mode
        @(negedge mclk);
        check_pc_sw(16'h1234, 1, "pc_write_active");

        // Scenario: pc_call_active
        reset_dut();
        inst_dest = 16'h0000; // not r0
        reg_dest_val = 16'h5678;
        reg_dest_wr = 0;
        reg_pc_call = 1;
        inst_bw = 0;
        @(negedge mclk);
        check_pc_sw(16'h5678, 1, "pc_call_active");

        // Scenario: pc_write_byte_mode
        reset_dut();
        inst_dest = 16'h0001; // r0 (PC)
        reg_dest_val = 16'hABCD;
        reg_dest_wr = 1;
        reg_pc_call = 0;
        inst_bw = 1; // byte mode
        @(negedge mclk);
        check_pc_sw(16'h00CD, 1, "pc_write_byte_mode");

        // Scenario: pc_write_word_mode
        reset_dut();
        inst_dest = 16'h0001; // r0 (PC)
        reg_dest_val = 16'hABCD;
        reg_dest_wr = 1;
        reg_pc_call = 0;
        inst_bw = 0; // word mode
        @(negedge mclk);
        check_pc_sw(16'hABCD, 1, "pc_write_word_mode");

        // Negative test: no write to PC
        reset_dut();
        inst_dest = 16'h0002; // r1, not r0
        reg_dest_val = 16'h1234;
        reg_dest_wr = 1;
        reg_pc_call = 0;
        inst_bw = 0;
        @(negedge mclk);
        check_pc_sw(16'h1234, 0, "no_pc_write");

        // Negative test: no write enable
        reset_dut();
        inst_dest = 16'h0001; // r0 (PC)
        reg_dest_val = 16'h1234;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        inst_bw = 0;
        @(negedge mclk);
        check_pc_sw(16'h1234, 0, "no_write_enable");

        $display("PASS: [REQ_PC_SWITCH]");
        $finish;
    end

endmodule
