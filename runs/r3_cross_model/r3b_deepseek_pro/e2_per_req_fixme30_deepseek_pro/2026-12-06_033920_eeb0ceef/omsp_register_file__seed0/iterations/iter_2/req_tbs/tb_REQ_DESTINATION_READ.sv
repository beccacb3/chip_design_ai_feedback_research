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
    logic [15:0] exp_r [0:15];

    // Task to initialize all inputs to inactive state
    task automatic init_inputs();
        alu_stat      = 4'b0;
        alu_stat_wr   = 4'b0;
        inst_bw       = 1'b1;  // Default to word operations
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
        exp_r[0]  = pc;
        exp_r[1]  = 16'h0000;
        exp_r[2]  = 16'h0000;
        exp_r[3]  = 16'h0000;
        exp_r[4]  = 16'h0000;
        exp_r[5]  = 16'h0000;
        exp_r[6]  = 16'h0000;
        exp_r[7]  = 16'h0000;
        exp_r[8]  = 16'h0000;
        exp_r[9]  = 16'h0000;
        exp_r[10] = 16'h0000;
        exp_r[11] = 16'h0000;
        exp_r[12] = 16'h0000;
        exp_r[13] = 16'h0000;
        exp_r[14] = 16'h0000;
        exp_r[15] = 16'h0000;
    endtask

    // Task to write a value to a specific register via DUT operations
    // r0: update pc (r0 always reflects pc)
    // r1: stack pointer, use reg_sp_wr with inst_dest[1] asserted
    // r2: status register, use reg_sr_wr with inst_dest[2] asserted
    // r3-r15: general purpose, use reg_dest_wr with inst_dest one-hot
    task automatic write_register(int reg_idx, logic [15:0] value);
        case (reg_idx)
            0: begin
                // r0 always reflects pc, update pc directly
                pc = value;
                exp_r[0] = value;
                @(posedge mclk);
            end
            1: begin
                // r1 is stack pointer, use dedicated SP write path
                // inst_dest[1] must be asserted for the write to take effect
                inst_dest    = 16'h0002;  // Select r1
                reg_sp_val   = value;
                reg_sp_wr    = 1'b1;
                @(posedge mclk);
                reg_sp_wr    = 1'b0;
                inst_dest    = 16'b0;
                exp_r[1]     = value;
            end
            2: begin
                // r2 is status register, use reg_sr_wr
                // inst_dest[2] must be asserted for the write to take effect
                inst_dest    = 16'h0004;  // Select r2
                reg_dest_val = value;
                reg_sr_wr    = 1'b1;
                @(posedge mclk);
                reg_sr_wr    = 1'b0;
                inst_dest    = 16'b0;
                exp_r[2]     = value;
            end
            default: begin
                // r3 through r15: general-purpose registers
                // inst_dest is one-hot: bit 0 = r0, bit 1 = r1, ..., bit 15 = r15
                inst_dest    = (16'b1 << reg_idx);
                reg_dest_val = value;
                reg_dest_wr  = 1'b1;
                @(posedge mclk);
                reg_dest_wr  = 1'b0;
                inst_dest    = 16'b0;
                exp_r[reg_idx] = value;
            end
        endcase
    endtask

    // Task to check reg_dest output against expected value for a given register index
    task automatic check_dest_read(int reg_idx);
        logic [15:0] expected;
        expected = exp_r[reg_idx];

        // Set inst_dest one-hot for this register
        inst_dest = (16'b1 << reg_idx);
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
        pc = 16'hABCD;
        exp_r[0] = 16'hABCD;
        #1;
        check_dest_read(0);

        pc = 16'h1234;
        exp_r[0] = 16'h1234;
        #1;
        check_dest_read(0);

        // Test r1 (stack pointer) - use SP write path with inst_dest[1]
        write_register(1, 16'hA5A5);
        check_dest_read(1);

        // Test r2 (status register) - use reg_sr_wr with inst_dest[2]
        write_register(2, 16'h5A5A);
        check_dest_read(2);

        // Test r3 through r15
        write_register(3,  16'h1111);
        check_dest_read(3);

        write_register(4,  16'h2222);
        check_dest_read(4);

        write_register(5,  16'h3333);
        check_dest_read(5);

        write_register(6,  16'h4444);
        check_dest_read(6);

        write_register(7,  16'h5555);
        check_dest_read(7);

        write_register(8,  16'h6666);
        check_dest_read(8);

        write_register(9,  16'h7777);
        check_dest_read(9);

        write_register(10, 16'h8888);
        check_dest_read(10);

        write_register(11, 16'h9999);
        check_dest_read(11);

        write_register(12, 16'hAAAA);
        check_dest_read(12);

        write_register(13, 16'hBBBB);
        check_dest_read(13);

        write_register(14, 16'hCCCC);
        check_dest_read(14);

        write_register(15, 16'hDDDD);
        check_dest_read(15);

        // Verify all registers retain their values by re-reading each one
        check_dest_read(0);
        check_dest_read(1);
        check_dest_read(2);
        check_dest_read(3);
        check_dest_read(4);
        check_dest_read(5);
        check_dest_read(6);
        check_dest_read(7);
        check_dest_read(8);
        check_dest_read(9);
        check_dest_read(10);
        check_dest_read(11);
        check_dest_read(12);
        check_dest_read(13);
        check_dest_read(14);
        check_dest_read(15);

        $display("PASS: [REQ_DESTINATION_READ]");
        $finish;
    end

endmodule
