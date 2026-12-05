`timescale 1ns/1ps

module tb_REQ_DESTINATION_READ;
    // DUT signals
    logic        cpuoff, gie, oscoff, scg1;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest, reg_src;
    logic [3:0]  status;
    logic [3:0]  alu_stat;
    logic [3:0]  alu_stat_wr;
    logic        inst_bw;
    logic [15:0] inst_dest, inst_src;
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
    logic [15:0] expected_regs [0:15];
    logic [15:0] expected_pc;
    int test_num;

    // Task to initialize all signals
    task init_signals();
        alu_stat = 4'b0;
        alu_stat_wr = 4'b0;
        inst_bw = 0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        puc = 1;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        pc = 16'h0000;
        expected_pc = 16'h0000;
        for (int i = 0; i < 16; i++) expected_regs[i] = 16'h0000;
    endtask

    // Task to wait for a clock edge
    task wait_clk();
        @(posedge mclk);
        #1;
    endtask

    // Task to write a general-purpose register (not r0, r2)
    task write_reg(input int reg_num, input logic [15:0] value);
        inst_dest = 16'h0001 << reg_num;
        reg_dest_val = value;
        reg_dest_wr = 1;
        wait_clk();
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        expected_regs[reg_num] = value;
        #1;
    endtask

    // Task to write PC
    task write_pc(input logic [15:0] value);
        pc = value;
        expected_pc = value;
        wait_clk();
        #1;
    endtask

    // Task to write status register (r2) with proper flag handling
    task write_r2(input logic [7:0] control_bits, input logic [3:0] flags);
        logic [15:0] r2_value;
        // Construct r2 value: control bits in [15:8], flags in [3:0], zeros in [7:4]
        r2_value = {control_bits, 4'b0000, flags};
        // Set ALU status and write enables for flags
        alu_stat = flags;
        alu_stat_wr = 4'b1111;
        // Set control bits via reg_dest_val
        inst_dest = 16'h0004; // r2
        reg_dest_val = r2_value;
        reg_dest_wr = 1;
        reg_sr_wr = 1;
        wait_clk();
        reg_dest_wr = 0;
        reg_sr_wr = 0;
        alu_stat_wr = 4'b0000;
        inst_dest = 16'h0000;
        // Expected value: control bits in [15:8], flags in [3:0]
        expected_regs[2] = r2_value;
        #1;
    endtask

    // Task to check reg_dest output
    task check_dest(input int reg_num, input logic [15:0] expected);
        logic [15:0] actual;
        inst_dest = 16'h0001 << reg_num;
        #1;
        actual = reg_dest;
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_DESTINATION_READ] reg_dest mismatch for r%0d: expected %04h, got %04h", reg_num, expected, actual);
        end
        inst_dest = 16'h0000;
    endtask

    // Main test sequence
    initial begin
        init_signals();
        wait_clk();
        puc = 0;
        wait_clk();
        #1;

        // Test 1: read_dest_r0 - PC value
        write_pc(16'h1234);
        check_dest(0, 16'h1234);
        $display("PASS: read_dest_r0");

        // Test 2: read_dest_r2 - Status register with proper flag handling
        write_r2(8'hAB, 4'b1101); // control bits 0xAB, flags C=1,Z=0,N=1,V=1
        check_dest(2, {8'hAB, 4'b0000, 4'b1101});
        $display("PASS: read_dest_r2");

        // Test 3: read_dest_r15
        write_reg(15, 16'hDEAD);
        check_dest(15, 16'hDEAD);
        $display("PASS: read_dest_r15");

        // Test 4: read_dest_r1
        write_reg(1, 16'h1111);
        check_dest(1, 16'h1111);
        $display("PASS: read_dest_r1");

        // Test 5: read_dest_r3
        write_reg(3, 16'h3333);
        check_dest(3, 16'h3333);
        $display("PASS: read_dest_r3");

        // Test 6: read_dest_r4
        write_reg(4, 16'h4444);
        check_dest(4, 16'h4444);
        $display("PASS: read_dest_r4");

        // Test 7: read_dest_r5
        write_reg(5, 16'h5555);
        check_dest(5, 16'h5555);
        $display("PASS: read_dest_r5");

        // Test 8: read_dest_r6
        write_reg(6, 16'h6666);
        check_dest(6, 16'h6666);
        $display("PASS: read_dest_r6");

        // Test 9: read_dest_r7
        write_reg(7, 16'h7777);
        check_dest(7, 16'h7777);
        $display("PASS: read_dest_r7");

        // Test 10: read_dest_r8
        write_reg(8, 16'h8888);
        check_dest(8, 16'h8888);
        $display("PASS: read_dest_r8");

        // Test 11: read_dest_r9
        write_reg(9, 16'h9999);
        check_dest(9, 16'h9999);
        $display("PASS: read_dest_r9");

        // Test 12: read_dest_r10
        write_reg(10, 16'hAAAA);
        check_dest(10, 16'hAAAA);
        $display("PASS: read_dest_r10");

        // Test 13: read_dest_r11
        write_reg(11, 16'hBBBB);
        check_dest(11, 16'hBBBB);
        $display("PASS: read_dest_r11");

        // Test 14: read_dest_r12
        write_reg(12, 16'hCCCC);
        check_dest(12, 16'hCCCC);
        $display("PASS: read_dest_r12");

        // Test 15: read_dest_r13
        write_reg(13, 16'hDDDD);
        check_dest(13, 16'hDDDD);
        $display("PASS: read_dest_r13");

        // Test 16: read_dest_r14
        write_reg(14, 16'hEEEE);
        check_dest(14, 16'hEEEE);
        $display("PASS: read_dest_r14");

        // Final check: r0 still reflects PC
        write_pc(16'h5678);
        check_dest(0, 16'h5678);
        $display("PASS: read_dest_r0_after_pc_update");

        $display("PASS: [REQ_DESTINATION_READ]");
        $finish;
    end

endmodule
