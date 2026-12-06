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
        .inst_src      (inst_src),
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

    // Expected register values (shadow model)
    logic [15:0] exp_r1, exp_r2, exp_r3, exp_r4, exp_r5, exp_r6, exp_r7;
    logic [15:0] exp_r8, exp_r9, exp_r10, exp_r11, exp_r12, exp_r13, exp_r14, exp_r15;

    // Task to apply reset
    task automatic apply_reset();
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        // After reset, all registers are 0
        exp_r1  = 16'h0000;
        exp_r2  = 16'h0000;
        exp_r3  = 16'h0000;
        exp_r4  = 16'h0000;
        exp_r5  = 16'h0000;
        exp_r6  = 16'h0000;
        exp_r7  = 16'h0000;
        exp_r8  = 16'h0000;
        exp_r9  = 16'h0000;
        exp_r10 = 16'h0000;
        exp_r11 = 16'h0000;
        exp_r12 = 16'h0000;
        exp_r13 = 16'h0000;
        exp_r14 = 16'h0000;
        exp_r15 = 16'h0000;
    endtask

    // Task to initialize a register to a known value via reg_dest_wr
    task automatic init_register(input [15:0] dest_onehot, input [15:0] value);
        inst_dest   <= dest_onehot;
        reg_dest_val <= value;
        reg_dest_wr  <= 1'b1;
        reg_incr     <= 1'b0;
        inst_bw      <= 1'b0; // word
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
        // Update expected value
        case (dest_onehot)
            16'h0002: exp_r1  = value;
            16'h0004: exp_r2  = value;
            16'h0008: exp_r3  = value;
            16'h0010: exp_r4  = value;
            16'h0020: exp_r5  = value;
            16'h0040: exp_r6  = value;
            16'h0080: exp_r7  = value;
            16'h0100: exp_r8  = value;
            16'h0200: exp_r9  = value;
            16'h0400: exp_r10 = value;
            16'h0800: exp_r11 = value;
            16'h1000: exp_r12 = value;
            16'h2000: exp_r13 = value;
            16'h4000: exp_r14 = value;
            16'h8000: exp_r15 = value;
        endcase
    endtask

    // Task to perform an increment operation and check result
    task automatic check_increment(
        input [15:0] src_onehot,
        input logic   bw,          // 0=word, 1=byte
        input [15:0] expected_val,
        input string  scenario_name
    );
        inst_src   <= src_onehot;
        inst_bw    <= bw;
        reg_incr   <= 1'b1;
        reg_dest_wr <= 1'b0;
        reg_sp_wr  <= 1'b0;
        reg_sr_wr  <= 1'b0;
        reg_sr_clr <= 1'b0;
        inst_dest  <= 16'h0000;
        @(posedge mclk);
        reg_incr   <= 1'b0;
        @(posedge mclk); // wait for output to settle

        // Check reg_src output
        if (reg_src !== expected_val) begin
            $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] %s: reg_src = 0x%04h, expected 0x%04h",
                   scenario_name, reg_src, expected_val);
        end
    endtask

    // Task to read a register via inst_src and verify value
    task automatic read_and_check(
        input [15:0] src_onehot,
        input [15:0] expected_val,
        input string  scenario_name
    );
        inst_src   <= src_onehot;
        inst_bw    <= 1'b0;
        reg_incr   <= 1'b0;
        reg_dest_wr <= 1'b0;
        reg_sp_wr  <= 1'b0;
        reg_sr_wr  <= 1'b0;
        reg_sr_clr <= 1'b0;
        inst_dest  <= 16'h0000;
        @(posedge mclk);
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
        @(posedge mclk);

        // =============================================
        // Test word_increment_r1
        // =============================================
        init_register(16'h0002, 16'h1234); // r1 = 0x1234
        // Expected: r1 incremented by 2, then bit 0 masked to 0
        // 0x1234 + 2 = 0x1236, bit 0 already 0 -> 0x1236
        check_increment(16'h0002, 1'b0, 16'h1236, "word_increment_r1");
        exp_r1 = 16'h1236;

        // =============================================
        // Test byte_increment_r1
        // =============================================
        init_register(16'h0002, 16'h1235); // r1 = 0x1235
        // Expected: r1 incremented by 1, then bit 0 masked to 0
        // 0x1235 + 1 = 0x1236, bit 0 already 0 -> 0x1236
        check_increment(16'h0002, 1'b1, 16'h1236, "byte_increment_r1");
        exp_r1 = 16'h1236;

        // =============================================
        // Test word_increment_r3
        // =============================================
        init_register(16'h0008, 16'hA000); // r3 = 0xA000
        check_increment(16'h0008, 1'b0, 16'hA002, "word_increment_r3");
        exp_r3 = 16'hA002;

        // =============================================
        // Test byte_increment_r3
        // =============================================
        init_register(16'h0008, 16'hA000); // r3 = 0xA000
        check_increment(16'h0008, 1'b1, 16'hA001, "byte_increment_r3");
        exp_r3 = 16'hA001;

        // =============================================
        // Test word_increment_r4
        // =============================================
        init_register(16'h0010, 16'hB000); // r4 = 0xB000
        check_increment(16'h0010, 1'b0, 16'hB002, "word_increment_r4");
        exp_r4 = 16'hB002;

        // =============================================
        // Test byte_increment_r4
        // =============================================
        init_register(16'h0010, 16'hB000); // r4 = 0xB000
        check_increment(16'h0010, 1'b1, 16'hB001, "byte_increment_r4");
        exp_r4 = 16'hB001;

        // =============================================
        // Test word_increment_r5
        // =============================================
        init_register(16'h0020, 16'hC000); // r5 = 0xC000
        check_increment(16'h0020, 1'b0, 16'hC002, "word_increment_r5");
        exp_r5 = 16'hC002;

        // =============================================
        // Test byte_increment_r5
        // =============================================
        init_register(16'h0020, 16'hC000); // r5 = 0xC000
        check_increment(16'h0020, 1'b1, 16'hC001, "byte_increment_r5");
        exp_r5 = 16'hC001;

        // =============================================
        // Test word_increment_r6
        // =============================================
        init_register(16'h0040, 16'hD000); // r6 = 0xD000
        check_increment(16'h0040, 1'b0, 16'hD002, "word_increment_r6");
        exp_r6 = 16'hD002;

        // =============================================
        // Test byte_increment_r6
        // =============================================
        init_register(16'h0040, 16'hD000); // r6 = 0xD000
        check_increment(16'h0040, 1'b1, 16'hD001, "byte_increment_r6");
        exp_r6 = 16'hD001;

        // =============================================
        // Test word_increment_r7
        // =============================================
        init_register(16'h0080, 16'hE000); // r7 = 0xE000
        check_increment(16'h0080, 1'b0, 16'hE002, "word_increment_r7");
        exp_r7 = 16'hE002;

        // =============================================
        // Test byte_increment_r7
        // =============================================
        init_register(16'h0080, 16'hE000); // r7 = 0xE000
        check_increment(16'h0080, 1'b1, 16'hE001, "byte_increment_r7");
        exp_r7 = 16'hE001;

        // =============================================
        // Test word_increment_r8
        // =============================================
        init_register(16'h0100, 16'hF000); // r8 = 0xF000
        check_increment(16'h0100, 1'b0, 16'hF002, "word_increment_r8");
        exp_r8 = 16'hF002;

        // =============================================
        // Test byte_increment_r8
        // =============================================
        init_register(16'h0100, 16'hF000); // r8 = 0xF000
        check_increment(16'h0100, 1'b1, 16'hF001, "byte_increment_r8");
        exp_r8 = 16'hF001;

        // =============================================
        // Test word_increment_r9
        // =============================================
        init_register(16'h0200, 16'h0000); // r9 = 0x0000
        check_increment(16'h0200, 1'b0, 16'h0002, "word_increment_r9");
        exp_r9 = 16'h0002;

        // =============================================
        // Test byte_increment_r9
        // =============================================
        init_register(16'h0200, 16'h0000); // r9 = 0x0000
        check_increment(16'h0200, 1'b1, 16'h0001, "byte_increment_r9");
        exp_r9 = 16'h0001;

        // =============================================
        // Test word_increment_r10
        // =============================================
        init_register(16'h0400, 16'h1000); // r10 = 0x1000
        check_increment(16'h0400, 1'b0, 16'h1002, "word_increment_r10");
        exp_r10 = 16'h1002;

        // =============================================
        // Test byte_increment_r10
        // =============================================
        init_register(16'h0400, 16'h1000); // r10 = 0x1000
        check_increment(16'h0400, 1'b1, 16'h1001, "byte_increment_r10");
        exp_r10 = 16'h1001;

        // =============================================
        // Test word_increment_r11
        // =============================================
        init_register(16'h0800, 16'h2000); // r11 = 0x2000
        check_increment(16'h0800, 1'b0, 16'h2002, "word_increment_r11");
        exp_r11 = 16'h2002;

        // =============================================
        // Test byte_increment_r11
        // =============================================
        init_register(16'h0800, 16'h2000); // r11 = 0x2000
        check_increment(16'h0800, 1'b1, 16'h2001, "byte_increment_r11");
        exp_r11 = 16'h2001;

        // =============================================
        // Test word_increment_r12
        // =============================================
        init_register(16'h1000, 16'h3000); // r12 = 0x3000
        check_increment(16'h1000, 1'b0, 16'h3002, "word_increment_r12");
        exp_r12 = 16'h3002;

        // =============================================
        // Test byte_increment_r12
        // =============================================
        init_register(16'h1000, 16'h3000); // r12 = 0x3000
        check_increment(16'h1000, 1'b1, 16'h3001, "byte_increment_r12");
        exp_r12 = 16'h3001;

        // =============================================
        // Test word_increment_r13
        // =============================================
        init_register(16'h2000, 16'h4000); // r13 = 0x4000
        check_increment(16'h2000, 1'b0, 16'h4002, "word_increment_r13");
        exp_r13 = 16'h4002;

        // =============================================
        // Test byte_increment_r13
        // =============================================
        init_register(16'h2000, 16'h4000); // r13 = 0x4000
        check_increment(16'h2000, 1'b1, 16'h4001, "byte_increment_r13");
        exp_r13 = 16'h4001;

        // =============================================
        // Test word_increment_r14
        // =============================================
        init_register(16'h4000, 16'h5000); // r14 = 0x5000
        check_increment(16'h4000, 1'b0, 16'h5002, "word_increment_r14");
        exp_r14 = 16'h5002;

        // =============================================
        // Test byte_increment_r14
        // =============================================
        init_register(16'h4000, 16'h5000); // r14 = 0x5000
        check_increment(16'h4000, 1'b1, 16'h5001, "byte_increment_r14");
        exp_r14 = 16'h5001;

        // =============================================
        // Test word_increment_r15
        // =============================================
        init_register(16'h8000, 16'h6000); // r15 = 0x6000
        check_increment(16'h8000, 1'b0, 16'h6002, "word_increment_r15");
        exp_r15 = 16'h6002;

        // =============================================
        // Test byte_increment_r15
        // =============================================
        init_register(16'h8000, 16'h6000); // r15 = 0x6000
        check_increment(16'h8000, 1'b1, 16'h6001, "byte_increment_r15");
        exp_r15 = 16'h6001;

        // =============================================
        // Test word_increment_wraparound
        // =============================================
        init_register(16'h0008, 16'hFFFE); // r3 = 0xFFFE
        // 0xFFFE + 2 = 0x0000 (wraparound)
        check_increment(16'h0008, 1'b0, 16'h0000, "word_increment_wraparound");
        exp_r3 = 16'h0000;

        // =============================================
        // Test byte_increment_wraparound
        // =============================================
        init_register(16'h0008, 16'hFFFF); // r3 = 0xFFFF
        // 0xFFFF + 1 = 0x0000 (wraparound)
        check_increment(16'h0008, 1'b1, 16'h0000, "byte_increment_wraparound");
        exp_r3 = 16'h0000;

        // =============================================
        // Test increment_with_sr_clr
        // When reg_sr_clr is asserted, inst_src_in becomes 16'h0004 (r2)
        // So increment should apply to r2
        // =============================================
        // Initialize r2 via reg_sr_wr
        inst_dest   <= 16'h0004; // r2
        reg_dest_val <= 16'h1234;
        reg_dest_wr  <= 1'b0;
        reg_sr_wr    <= 1'b1;
        reg_sr_clr   <= 1'b0;
        reg_incr     <= 1'b0;
        inst_bw      <= 1'b0;
        inst_src     <= 16'h0000;
        alu_stat     <= 4'b0000;
        alu_stat_wr  <= 4'b0000;
        reg_sp_wr    <= 1'b0;
        reg_pc_call  <= 1'b0;
        reg_sp_val   <= 16'h0000;
        pc           <= 16'h0000;
        @(posedge mclk);
        reg_sr_wr    <= 1'b0;
        exp_r2 = 16'h1234;

        // Now perform increment with reg_sr_clr asserted
        // inst_src_in should be 16'h0004, so r2 gets incremented
        inst_src     <= 16'h0000; // doesn't matter, overridden by sr_clr
        inst_bw      <= 1'b0;     // word increment
        reg_incr     <= 1'b1;
        reg_sr_clr   <= 1'b1;
        reg_dest_wr  <= 1'b0;
        reg_sr_wr    <= 1'b0;
        inst_dest    <= 16'h0000;
        @(posedge mclk);
        reg_incr     <= 1'b0;
        reg_sr_clr   <= 1'b0;
        @(posedge mclk); // wait for output to settle

        // Expected: r2 = 0x1234 + 2 = 0x1236
        // Read back r2 via inst_src
        inst_src     <= 16'h0004;
        @(posedge mclk);
        @(posedge mclk);
        if (reg_src !== 16'h1236) begin
            $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] increment_with_sr_clr: reg_src = 0x%04h, expected 0x1236",
                   reg_src);
        end
        exp_r2 = 16'h1236;

        // =============================================
        // Additional check: r1 bit 0 masking with odd increment
        // =============================================
        init_register(16'h0002, 16'h0001); // r1 = 0x0001
        // Word increment: 0x0001 + 2 = 0x0003, bit 0 masked -> 0x0002
        check_increment(16'h0002, 1'b0, 16'h0002, "word_increment_r1_bit0_mask");
        exp_r1 = 16'h0002;

        init_register(16'h0002, 16'h0002); // r1 = 0x0002
        // Byte increment: 0x0002 + 1 = 0x0003, bit 0 masked -> 0x0002
        check_increment(16'h0002, 1'b1, 16'h0002, "byte_increment_r1_bit0_mask");
        exp_r1 = 16'h0002;

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_REGISTER_INCREMENT]");
        $finish;
    end

endmodule
