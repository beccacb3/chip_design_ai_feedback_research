`timescale 1ns / 1ps

module tb_REQ_REGISTER_INCREMENT;

    // DUT signals
    logic               cpuoff;
    logic               gie;
    logic               oscoff;
    logic [15:0]        pc_sw;
    logic               pc_sw_wr;
    logic [15:0]        reg_dest;
    logic [15:0]        reg_src;
    logic               scg1;
    logic [3:0]         status;

    logic [3:0]         alu_stat;
    logic [3:0]         alu_stat_wr;
    logic               inst_bw;
    logic [15:0]        inst_dest;
    logic [15:0]        inst_src;
    logic               mclk;
    logic [15:0]        pc;
    logic               puc;
    logic [15:0]        reg_dest_val;
    logic               reg_dest_wr;
    logic               reg_pc_call;
    logic [15:0]        reg_sp_val;
    logic               reg_sp_wr;
    logic               reg_sr_wr;
    logic               reg_sr_clr;
    logic               reg_incr;

    // DUT instantiation
    omsp_register_file dut (
        .cpuoff         (cpuoff),
        .gie            (gie),
        .oscoff         (oscoff),
        .pc_sw          (pc_sw),
        .pc_sw_wr       (pc_sw_wr),
        .reg_dest       (reg_dest),
        .reg_src        (reg_src),
        .scg1           (scg1),
        .status         (status),
        .alu_stat       (alu_stat),
        .alu_stat_wr    (alu_stat_wr),
        .inst_bw        (inst_bw),
        .inst_dest      (inst_dest),
        .inst_src       (inst_src),
        .mclk           (mclk),
        .pc             (pc),
        .puc            (puc),
        .reg_dest_val   (reg_dest_val),
        .reg_dest_wr    (reg_dest_wr),
        .reg_pc_call    (reg_pc_call),
        .reg_sp_val     (reg_sp_val),
        .reg_sp_wr      (reg_sp_wr),
        .reg_sr_wr      (reg_sr_wr),
        .reg_sr_clr     (reg_sr_clr),
        .reg_incr       (reg_incr)
    );

    // Clock generation
    always #5 mclk = ~mclk;

    // Task to apply reset
    task automatic apply_reset();
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        @(posedge mclk);
    endtask

    // Task to initialize a general-purpose register (r3-r15) via reg_dest_wr
    task automatic init_gpr(input [15:0] dest_onehot, input [15:0] value);
        inst_dest    <= dest_onehot;
        reg_dest_val <= value;
        reg_dest_wr  <= 1'b1;
        reg_incr     <= 1'b0;
        inst_bw      <= 1'b0;
        inst_src     <= 16'h0000;
        reg_sp_wr    <= 1'b0;
        reg_sr_wr    <= 1'b0;
        reg_sr_clr   <= 1'b0;
        alu_stat     <= 4'b0000;
        alu_stat_wr  <= 4'b0000;
        reg_pc_call  <= 1'b0;
        reg_sp_val   <= 16'h0000;
        pc           <= 16'h0000;
        @(posedge mclk);
        reg_dest_wr  <= 1'b0;
        @(posedge mclk);
    endtask

    // Task to initialize r1 (stack pointer) via reg_sp_wr
    task automatic init_r1(input [15:0] value);
        reg_sp_val   <= value;
        reg_sp_wr    <= 1'b1;
        reg_dest_wr  <= 1'b0;
        reg_incr     <= 1'b0;
        inst_bw      <= 1'b0;
        inst_src     <= 16'h0000;
        inst_dest    <= 16'h0000;
        reg_sr_wr    <= 1'b0;
        reg_sr_clr   <= 1'b0;
        alu_stat     <= 4'b0000;
        alu_stat_wr  <= 4'b0000;
        reg_pc_call  <= 1'b0;
        reg_dest_val <= 16'h0000;
        pc           <= 16'h0000;
        @(posedge mclk);
        reg_sp_wr    <= 1'b0;
        @(posedge mclk);
    endtask

    // Task to initialize r2 (status register) via reg_sr_wr
    task automatic init_r2(input [15:0] value);
        inst_dest    <= 16'h0004;
        reg_dest_val <= value;
        reg_sr_wr    <= 1'b1;
        reg_dest_wr  <= 1'b0;
        reg_incr     <= 1'b0;
        inst_bw      <= 1'b0;
        inst_src     <= 16'h0000;
        reg_sp_wr    <= 1'b0;
        reg_sr_clr   <= 1'b0;
        alu_stat     <= 4'b0000;
        alu_stat_wr  <= 4'b0000;
        reg_pc_call  <= 1'b0;
        reg_sp_val   <= 16'h0000;
        pc           <= 16'h0000;
        @(posedge mclk);
        reg_sr_wr    <= 1'b0;
        @(posedge mclk);
    endtask

    // Task to perform an increment operation and check result
    task automatic check_increment(
        input [15:0] src_onehot,
        input logic   bw,          // 0=word, 1=byte
        input [15:0] expected_val,
        input string  scenario_name
    );
        inst_src    <= src_onehot;
        inst_bw     <= bw;
        reg_incr    <= 1'b1;
        reg_dest_wr <= 1'b0;
        reg_sp_wr   <= 1'b0;
        reg_sr_wr   <= 1'b0;
        reg_sr_clr  <= 1'b0;
        inst_dest   <= 16'h0000;
        @(posedge mclk);
        reg_incr    <= 1'b0;
        @(posedge mclk); // wait for output to settle

        if (reg_src !== expected_val) begin
            $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] %s: reg_src = 0x%04h, expected 0x%04h",
                   scenario_name, reg_src, expected_val);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        mclk        = 1'b0;
        puc         = 1'b0;
        alu_stat    = 4'b0000;
        alu_stat_wr = 4'b0000;
        inst_bw     = 1'b0;
        inst_dest   = 16'h0000;
        inst_src    = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 1'b0;
        reg_pc_call = 1'b0;
        reg_sp_val  = 16'h0000;
        reg_sp_wr   = 1'b0;
        reg_sr_wr   = 1'b0;
        reg_sr_clr  = 1'b0;
        reg_incr    = 1'b0;
        pc          = 16'h0000;

        // Apply reset
        apply_reset();

        // =============================================
        // Test word_increment_r1
        // r1 = 0x1234, word inc (+2) -> 0x1236, bit0 already 0
        // =============================================
        init_r1(16'h1234);
        check_increment(16'h0002, 1'b0, 16'h1236, "word_increment_r1");

        // =============================================
        // Test byte_increment_r1
        // r1 = 0x1235, byte inc (+1) -> 0x1236, bit0 masked -> 0x1236
        // =============================================
        init_r1(16'h1235);
        check_increment(16'h0002, 1'b1, 16'h1236, "byte_increment_r1");

        // =============================================
        // Test word_increment_r3
        // =============================================
        init_gpr(16'h0008, 16'hA000);
        check_increment(16'h0008, 1'b0, 16'hA002, "word_increment_r3");

        // =============================================
        // Test byte_increment_r3
        // =============================================
        init_gpr(16'h0008, 16'hA000);
        check_increment(16'h0008, 1'b1, 16'hA001, "byte_increment_r3");

        // =============================================
        // Test word_increment_r4
        // =============================================
        init_gpr(16'h0010, 16'hB000);
        check_increment(16'h0010, 1'b0, 16'hB002, "word_increment_r4");

        // =============================================
        // Test byte_increment_r4
        // =============================================
        init_gpr(16'h0010, 16'hB000);
        check_increment(16'h0010, 1'b1, 16'hB001, "byte_increment_r4");

        // =============================================
        // Test word_increment_r5
        // =============================================
        init_gpr(16'h0020, 16'hC000);
        check_increment(16'h0020, 1'b0, 16'hC002, "word_increment_r5");

        // =============================================
        // Test byte_increment_r5
        // =============================================
        init_gpr(16'h0020, 16'hC000);
        check_increment(16'h0020, 1'b1, 16'hC001, "byte_increment_r5");

        // =============================================
        // Test word_increment_r6
        // =============================================
        init_gpr(16'h0040, 16'hD000);
        check_increment(16'h0040, 1'b0, 16'hD002, "word_increment_r6");

        // =============================================
        // Test byte_increment_r6
        // =============================================
        init_gpr(16'h0040, 16'hD000);
        check_increment(16'h0040, 1'b1, 16'hD001, "byte_increment_r6");

        // =============================================
        // Test word_increment_r7
        // =============================================
        init_gpr(16'h0080, 16'hE000);
        check_increment(16'h0080, 1'b0, 16'hE002, "word_increment_r7");

        // =============================================
        // Test byte_increment_r7
        // =============================================
        init_gpr(16'h0080, 16'hE000);
        check_increment(16'h0080, 1'b1, 16'hE001, "byte_increment_r7");

        // =============================================
        // Test word_increment_r8
        // =============================================
        init_gpr(16'h0100, 16'hF000);
        check_increment(16'h0100, 1'b0, 16'hF002, "word_increment_r8");

        // =============================================
        // Test byte_increment_r8
        // =============================================
        init_gpr(16'h0100, 16'hF000);
        check_increment(16'h0100, 1'b1, 16'hF001, "byte_increment_r8");

        // =============================================
        // Test word_increment_r9
        // =============================================
        init_gpr(16'h0200, 16'h0000);
        check_increment(16'h0200, 1'b0, 16'h0002, "word_increment_r9");

        // =============================================
        // Test byte_increment_r9
        // =============================================
        init_gpr(16'h0200, 16'h0000);
        check_increment(16'h0200, 1'b1, 16'h0001, "byte_increment_r9");

        // =============================================
        // Test word_increment_r10
        // =============================================
        init_gpr(16'h0400, 16'h1000);
        check_increment(16'h0400, 1'b0, 16'h1002, "word_increment_r10");

        // =============================================
        // Test byte_increment_r10
        // =============================================
        init_gpr(16'h0400, 16'h1000);
        check_increment(16'h0400, 1'b1, 16'h1001, "byte_increment_r10");

        // =============================================
        // Test word_increment_r11
        // =============================================
        init_gpr(16'h0800, 16'h2000);
        check_increment(16'h0800, 1'b0, 16'h2002, "word_increment_r11");

        // =============================================
        // Test byte_increment_r11
        // =============================================
        init_gpr(16'h0800, 16'h2000);
        check_increment(16'h0800, 1'b1, 16'h2001, "byte_increment_r11");

        // =============================================
        // Test word_increment_r12
        // =============================================
        init_gpr(16'h1000, 16'h3000);
        check_increment(16'h1000, 1'b0, 16'h3002, "word_increment_r12");

        // =============================================
        // Test byte_increment_r12
        // =============================================
        init_gpr(16'h1000, 16'h3000);
        check_increment(16'h1000, 1'b1, 16'h3001, "byte_increment_r12");

        // =============================================
        // Test word_increment_r13
        // =============================================
        init_gpr(16'h2000, 16'h4000);
        check_increment(16'h2000, 1'b0, 16'h4002, "word_increment_r13");

        // =============================================
        // Test byte_increment_r13
        // =============================================
        init_gpr(16'h2000, 16'h4000);
        check_increment(16'h2000, 1'b1, 16'h4001, "byte_increment_r13");

        // =============================================
        // Test word_increment_r14
        // =============================================
        init_gpr(16'h4000, 16'h5000);
        check_increment(16'h4000, 1'b0, 16'h5002, "word_increment_r14");

        // =============================================
        // Test byte_increment_r14
        // =============================================
        init_gpr(16'h4000, 16'h5000);
        check_increment(16'h4000, 1'b1, 16'h5001, "byte_increment_r14");

        // =============================================
        // Test word_increment_r15
        // =============================================
        init_gpr(16'h8000, 16'h6000);
        check_increment(16'h8000, 1'b0, 16'h6002, "word_increment_r15");

        // =============================================
        // Test byte_increment_r15
        // =============================================
        init_gpr(16'h8000, 16'h6000);
        check_increment(16'h8000, 1'b1, 16'h6001, "byte_increment_r15");

        // =============================================
        // Test word_increment_wraparound
        // =============================================
        init_gpr(16'h0008, 16'hFFFE);
        check_increment(16'h0008, 1'b0, 16'h0000, "word_increment_wraparound");

        // =============================================
        // Test byte_increment_wraparound
        // =============================================
        init_gpr(16'h0008, 16'hFFFF);
        check_increment(16'h0008, 1'b1, 16'h0000, "byte_increment_wraparound");

        // =============================================
        // Test increment_with_sr_clr
        // When reg_sr_clr is asserted, inst_src_in becomes 16'h0004 (r2)
        // So increment should apply to r2
        // =============================================
        // Initialize r2 via reg_sr_wr
        init_r2(16'h1234);

        // Now perform increment with reg_sr_clr asserted
        // inst_src_in should be 16'h0004, so r2 gets incremented
        inst_src    <= 16'h0000;
        inst_bw     <= 1'b0;     // word increment
        reg_incr    <= 1'b1;
        reg_sr_clr  <= 1'b1;
        reg_dest_wr <= 1'b0;
        reg_sr_wr   <= 1'b0;
        inst_dest   <= 16'h0000;
        @(posedge mclk);
        reg_incr    <= 1'b0;
        reg_sr_clr  <= 1'b0;
        @(posedge mclk); // wait for output to settle

        // Expected: r2 = 0x1234 + 2 = 0x1236
        // Read back r2 via inst_src
        inst_src    <= 16'h0004;
        @(posedge mclk);
        @(posedge mclk);
        if (reg_src !== 16'h1236) begin
            $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] increment_with_sr_clr: reg_src = 0x%04h, expected 0x1236",
                   reg_src);
        end

        // =============================================
        // Additional check: r1 bit 0 masking with odd increment
        // =============================================
        // Word increment: 0x0001 + 2 = 0x0003, bit 0 masked -> 0x0002
        init_r1(16'h0001);
        check_increment(16'h0002, 1'b0, 16'h0002, "word_increment_r1_bit0_mask");

        // Byte increment: 0x0002 + 1 = 0x0003, bit 0 masked -> 0x0002
        init_r1(16'h0002);
        check_increment(16'h0002, 1'b1, 16'h0002, "byte_increment_r1_bit0_mask");

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_REGISTER_INCREMENT]");
        $finish;
    end

endmodule
