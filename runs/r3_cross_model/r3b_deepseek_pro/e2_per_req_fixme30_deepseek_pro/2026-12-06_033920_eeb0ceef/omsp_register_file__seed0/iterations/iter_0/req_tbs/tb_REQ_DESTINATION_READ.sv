`timescale 1ns / 1ps

module tb_REQ_DESTINATION_READ;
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

    // Expected register values (model)
    logic [15:0] exp_r0, exp_r1, exp_r2, exp_r3, exp_r4, exp_r5, exp_r6, exp_r7;
    logic [15:0] exp_r8, exp_r9, exp_r10, exp_r11, exp_r12, exp_r13, exp_r14, exp_r15;

    // Task to initialize all inputs to inactive state
    task automatic init_inputs();
        alu_stat      = 4'b0;
        alu_stat_wr   = 4'b0;
        inst_bw       = 1'b0;
        inst_dest     = 16'b0;
        inst_src      = 16'b0;
        pc            = 16'h0000;
        reg_dest_val  = 16'h0000;
        reg_dest_wr   = 1'b0;
        reg_pc_call   = 1'b0;
        reg_sp_val    = 16'h0000;
        reg_sp_wr     = 1'b0;
        reg_sr_wr     = 1'b0;
        reg_sr_clr    = 1'b0;
        reg_incr      = 1'b0;
    endtask

    // Task to apply reset
    task automatic apply_reset();
        puc = 1'b1;
        @(posedge mclk);
        puc = 1'b0;
        // After reset, all registers are 0, but r0 always reflects pc
        exp_r0  = pc;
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

    // Task to write a value to a specific register via DUT operations
    // Uses reg_dest_wr and inst_dest to write to general registers (r1-r15)
    // For r0, we just change pc (since r0 always reflects pc)
    // For r2 (status), we use reg_sr_wr to write full value
    task automatic write_register(int reg_idx, logic [15:0] value);
        case (reg_idx)
            0: begin
                // r0 always reflects pc, so update pc
                pc = value;
                exp_r0 = value;
                // No clock edge needed for pc change to affect r0? 
                // r0 is combinational from pc, but we'll wait for stability
                @(posedge mclk);
            end
            1: begin
                inst_dest = 16'h0002; // bit 1 set
                reg_dest_val = value;
                reg_dest_wr = 1'b1;
                @(posedge mclk);
                reg_dest_wr = 1'b0;
                inst_dest = 16'b0;
                exp_r1 = value;
            end
            2: begin
                // r2 is status register, use reg_sr_wr
                reg_dest_val = value;
                reg_sr_wr = 1'b1;
                @(posedge mclk);
                reg_sr_wr = 1'b0;
                exp_r2 = value;
            end
            3: begin
                inst_dest = 16'h0008; // bit 3 set
                reg_dest_val = value;
                reg_dest_wr = 1'b1;
                @(posedge mclk);
                reg_dest_wr = 1'b0;
                inst_dest = 16'b0;
                exp_r3 = value;
            end
            4: begin
                inst_dest = 16'h0010; // bit 4 set
                reg_dest_val = value;
                reg_dest_wr = 1'b1;
                @(posedge mclk);
                reg_dest_wr = 1'b0;
                inst_dest = 16'b0;
                exp_r4 = value;
            end
            5: begin
                inst_dest = 16'h0020; // bit 5 set
                reg_dest_val = value;
                reg_dest_wr = 1'b1;
                @(posedge mclk);
                reg_dest_wr = 1'b0;
                inst_dest = 16'b0;
                exp_r5 = value;
            end
            6: begin
                inst_dest = 16'h0040; // bit 6 set
                reg_dest_val = value;
                reg_dest_wr = 1'b1;
                @(posedge mclk);
                reg_dest_wr = 1'b0;
                inst_dest = 16'b0;
                exp_r6 = value;
            end
            7: begin
                inst_dest = 16'h0080; // bit 7 set
                reg_dest_val = value;
                reg_dest_wr = 1'b1;
                @(posedge mclk);
                reg_dest_wr = 1'b0;
                inst_dest = 16'b0;
                exp_r7 = value;
            end
            8: begin
                inst_dest = 16'h0100; // bit 8 set
                reg_dest_val = value;
                reg_dest_wr = 1'b1;
                @(posedge mclk);
                reg_dest_wr = 1'b0;
                inst_dest = 16'b0;
                exp_r8 = value;
            end
            9: begin
                inst_dest = 16'h0200; // bit 9 set
                reg_dest_val = value;
                reg_dest_wr = 1'b1;
                @(posedge mclk);
                reg_dest_wr = 1'b0;
                inst_dest = 16'b0;
                exp_r9 = value;
            end
            10: begin
                inst_dest = 16'h0400; // bit 10 set
                reg_dest_val = value;
                reg_dest_wr = 1'b1;
                @(posedge mclk);
                reg_dest_wr = 1'b0;
                inst_dest = 16'b0;
                exp_r10 = value;
            end
            11: begin
                inst_dest = 16'h0800; // bit 11 set
                reg_dest_val = value;
                reg_dest_wr = 1'b1;
                @(posedge mclk);
                reg_dest_wr = 1'b0;
                inst_dest = 16'b0;
                exp_r11 = value;
            end
            12: begin
                inst_dest = 16'h1000; // bit 12 set
                reg_dest_val = value;
                reg_dest_wr = 1'b1;
                @(posedge mclk);
                reg_dest_wr = 1'b0;
                inst_dest = 16'b0;
                exp_r12 = value;
            end
            13: begin
                inst_dest = 16'h2000; // bit 13 set
                reg_dest_val = value;
                reg_dest_wr = 1'b1;
                @(posedge mclk);
                reg_dest_wr = 1'b0;
                inst_dest = 16'b0;
                exp_r13 = value;
            end
            14: begin
                inst_dest = 16'h4000; // bit 14 set
                reg_dest_val = value;
                reg_dest_wr = 1'b1;
                @(posedge mclk);
                reg_dest_wr = 1'b0;
                inst_dest = 16'b0;
                exp_r14 = value;
            end
            15: begin
                inst_dest = 16'h8000; // bit 15 set
                reg_dest_val = value;
                reg_dest_wr = 1'b1;
                @(posedge mclk);
                reg_dest_wr = 1'b0;
                inst_dest = 16'b0;
                exp_r15 = value;
            end
        endcase
    endtask

    // Task to check reg_dest output against expected value for a given register index
    task automatic check_dest_read(int reg_idx);
        logic [15:0] expected;
        case (reg_idx)
            0:  expected = exp_r0;
            1:  expected = exp_r1;
            2:  expected = exp_r2;
            3:  expected = exp_r3;
            4:  expected = exp_r4;
            5:  expected = exp_r5;
            6:  expected = exp_r6;
            7:  expected = exp_r7;
            8:  expected = exp_r8;
            9:  expected = exp_r9;
            10: expected = exp_r10;
            11: expected = exp_r11;
            12: expected = exp_r12;
            13: expected = exp_r13;
            14: expected = exp_r14;
            15: expected = exp_r15;
            default: expected = 16'hxxxx;
        endcase

        // Set inst_dest one-hot for this register
        inst_dest = (1 << reg_idx);
        // Allow combinational propagation
        #1;
        if (reg_dest !== expected) begin
            $fatal(1, "FAIL: [REQ_DESTINATION_READ] reg_dest for r%0d mismatch. Expected 0x%04h, got 0x%04h",
                   reg_idx, expected, reg_dest);
        end
        inst_dest = 16'b0;
    endtask

    // Main test sequence
    initial begin
        // Initialize
        mclk = 0;
        init_inputs();
        apply_reset();

        // Test r0: always reflects pc
        // Write a value to pc and check r0 via reg_dest
        pc = 16'hABCD;
        exp_r0 = 16'hABCD;
        #1;
        check_dest_read(0);

        pc = 16'h1234;
        exp_r0 = 16'h1234;
        #1;
        check_dest_read(0);

        // Test r1
        write_register(1, 16'hA5A5);
        check_dest_read(1);

        // Test r2 (status register)
        write_register(2, 16'h5A5A);
        check_dest_read(2);

        // Test r3
        write_register(3, 16'h1111);
        check_dest_read(3);

        // Test r4
        write_register(4, 16'h2222);
        check_dest_read(4);

        // Test r5
        write_register(5, 16'h3333);
        check_dest_read(5);

        // Test r6
        write_register(6, 16'h4444);
        check_dest_read(6);

        // Test r7
        write_register(7, 16'h5555);
        check_dest_read(7);

        // Test r8
        write_register(8, 16'h6666);
        check_dest_read(8);

        // Test r9
        write_register(9, 16'h7777);
        check_dest_read(9);

        // Test r10
        write_register(10, 16'h8888);
        check_dest_read(10);

        // Test r11
        write_register(11, 16'h9999);
        check_dest_read(11);

        // Test r12
        write_register(12, 16'hAAAA);
        check_dest_read(12);

        // Test r13
        write_register(13, 16'hBBBB);
        check_dest_read(13);

        // Test r14
        write_register(14, 16'hCCCC);
        check_dest_read(14);

        // Test r15
        write_register(15, 16'hDDDD);
        check_dest_read(15);

        // Additional corner: verify that when inst_dest is all zeros, reg_dest is 0? 
        // Specification says reg_dest is a mux of all registers selected by one-hot inst_dest.
        // If no bit is set, output is undefined or 0. We'll check it's not driven to some unexpected value.
        // But we won't fail if it's X, just note. However, to be safe, we check that with no selection,
        // it doesn't match any register erroneously.
        inst_dest = 16'b0;
        #1;
        // Not checking specific value, but ensure it's not matching a register when not selected
        // We'll skip this check to avoid false failures on X.

        $display("PASS: [REQ_DESTINATION_READ]");
        $finish;
    end

endmodule
