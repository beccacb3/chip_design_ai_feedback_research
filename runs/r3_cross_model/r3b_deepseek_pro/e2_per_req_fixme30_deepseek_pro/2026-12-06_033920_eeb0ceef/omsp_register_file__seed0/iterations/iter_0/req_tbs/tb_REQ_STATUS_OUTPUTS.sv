`timescale 1ns / 1ps

module tb_REQ_STATUS_OUTPUTS;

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
    initial begin
        mclk = 1'b0;
        forever #5 mclk = ~mclk;
    end

    // Task to apply reset
    task automatic apply_reset();
        puc = 1'b1;
        @(posedge mclk);
        @(negedge mclk);
        puc = 1'b0;
        @(negedge mclk);
    endtask

    // Task to initialize all inputs to inactive/default state
    task automatic init_inputs();
        alu_stat        = 4'b0000;
        alu_stat_wr     = 4'b0000;
        inst_bw         = 1'b0;
        inst_dest       = 16'h0000;
        inst_src        = 16'h0000;
        pc              = 16'h0000;
        reg_dest_val    = 16'h0000;
        reg_dest_wr     = 1'b0;
        reg_pc_call     = 1'b0;
        reg_sp_val      = 16'h0000;
        reg_sp_wr       = 1'b0;
        reg_sr_wr       = 1'b0;
        reg_sr_clr      = 1'b0;
        reg_incr        = 1'b0;
    endtask

    // Task to write to status register (r2) via reg_dest_wr
    // inst_dest must be one-hot for r2 (bit 2 set)
    task automatic write_r2(input [15:0] value);
        inst_dest       = 16'h0004;  // one-hot for r2
        reg_dest_val    = value;
        reg_dest_wr     = 1'b1;
        inst_bw         = 1'b0;      // word operation
        @(posedge mclk);
        @(negedge mclk);
        reg_dest_wr     = 1'b0;
        inst_dest       = 16'h0000;
    endtask

    // Task to write to status register via reg_sr_wr (using alu_stat and alu_stat_wr)
    // This updates only the bits selected by alu_stat_wr
    task automatic write_r2_sr_wr(input [3:0] new_status, input [3:0] wr_mask);
        alu_stat        = new_status;
        alu_stat_wr     = wr_mask;
        reg_sr_wr       = 1'b1;
        @(posedge mclk);
        @(negedge mclk);
        reg_sr_wr       = 1'b0;
        alu_stat_wr     = 4'b0000;
    endtask

    // Task to clear status register via reg_sr_clr
    task automatic clear_r2();
        reg_sr_clr = 1'b1;
        @(posedge mclk);
        @(negedge mclk);
        reg_sr_clr = 1'b0;
    endtask

    // Task to check status flags output (V, N, Z, C)
    task automatic check_status_flags(input [3:0] expected);
        if (status !== expected) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] status flags mismatch. Expected %b, got %b", expected, status);
        end
    endtask

    // Task to check gie output
    task automatic check_gie(input logic expected);
        if (gie !== expected) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] gie mismatch. Expected %b, got %b", expected, gie);
        end
    endtask

    // Task to check cpuoff output
    task automatic check_cpuoff(input logic expected);
        if (cpuoff !== expected) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff mismatch. Expected %b, got %b", expected, cpuoff);
        end
    endtask

    // Task to check oscoff output
    task automatic check_oscoff(input logic expected);
        if (oscoff !== expected) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] oscoff mismatch. Expected %b, got %b", expected, oscoff);
        end
    endtask

    // Task to check scg1 output
    task automatic check_scg1(input logic expected);
        if (scg1 !== expected) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] scg1 mismatch. Expected %b, got %b", expected, scg1);
        end
    endtask

    // Main test sequence
    initial begin
        init_inputs();
        apply_reset();

        // After reset, all status bits and control outputs should be 0
        check_status_flags(4'b0000);
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);

        // =============================================
        // Test: status_flags_output
        // Write various values to r2 and verify status[3:0] reflects bits 8,2,1,0
        // =============================================
        $display("Test: status_flags_output");

        // Write 16'h0100 -> bit 8 = 1 (V), bits 2,1,0 = 0
        write_r2(16'h0100);
        check_status_flags(4'b1000); // V=1, N=0, Z=0, C=0

        // Write 16'h0004 -> bit 2 = 1 (Z)
        write_r2(16'h0004);
        check_status_flags(4'b0100); // V=0, N=0, Z=1, C=0

        // Write 16'h0002 -> bit 1 = 1 (N)
        write_r2(16'h0002);
        check_status_flags(4'b0010); // V=0, N=1, Z=0, C=0

        // Write 16'h0001 -> bit 0 = 1 (C)
        write_r2(16'h0001);
        check_status_flags(4'b0001); // V=0, N=0, Z=0, C=1

        // Write 16'h0107 -> all flags set
        write_r2(16'h0107);
        check_status_flags(4'b1111); // V=1, N=1, Z=1, C=1

        // Clear r2 and verify flags are 0
        clear_r2();
        check_status_flags(4'b0000);

        // =============================================
        // Test: gie_output_set and gie_output_clear
        // gie is bit 3 of r2
        // =============================================
        $display("Test: gie_output_set and gie_output_clear");

        // Set gie (bit 3)
        write_r2(16'h0008);
        check_gie(1'b1);

        // Clear gie
        write_r2(16'h0000);
        check_gie(1'b0);

        // =============================================
        // Test: cpuoff_output_set and cpuoff_output_clear
        // cpuoff is bit 4 of r2
        // =============================================
        $display("Test: cpuoff_output_set and cpuoff_output_clear");

        // Set cpuoff (bit 4)
        write_r2(16'h0010);
        check_cpuoff(1'b1);

        // Clear cpuoff
        write_r2(16'h0000);
        check_cpuoff(1'b0);

        // =============================================
        // Test: oscoff_output_set and oscoff_output_clear
        // oscoff is bit 5 of r2
        // =============================================
        $display("Test: oscoff_output_set and oscoff_output_clear");

        // Set oscoff (bit 5)
        write_r2(16'h0020);
        check_oscoff(1'b1);

        // Clear oscoff
        write_r2(16'h0000);
        check_oscoff(1'b0);

        // =============================================
        // Test: scg1_output_set and scg1_output_clear
        // scg1 is bit 7 of r2
        // =============================================
        $display("Test: scg1_output_set and scg1_output_clear");

        // Set scg1 (bit 7)
        write_r2(16'h0080);
        check_scg1(1'b1);

        // Clear scg1
        write_r2(16'h0000);
        check_scg1(1'b0);

        // =============================================
        // Test: cpuoff_immediate_write
        // When r2 is written via reg_dest_wr, cpuoff should reflect
        // the new value immediately (combinational next value)
        // =============================================
        $display("Test: cpuoff_immediate_write");

        // First, ensure cpuoff is 0
        write_r2(16'h0000);
        check_cpuoff(1'b0);

        // Now set up a write to r2 with cpuoff bit set, but don't clock yet
        inst_dest       = 16'h0004;  // r2
        reg_dest_val    = 16'h0010;  // cpuoff bit set
        reg_dest_wr     = 1'b1;
        inst_bw         = 1'b0;

        // Wait a small amount of time for combinational logic to settle
        #1;

        // Check that cpuoff is already 1 (immediate/combination output)
        if (cpuoff !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff_immediate_write: cpuoff should be 1 immediately when r2_wr is active with cpuoff bit set");
        end

        // Clock the write
        @(posedge mclk);
        @(negedge mclk);
        reg_dest_wr = 1'b0;
        inst_dest   = 16'h0000;

        // Verify cpuoff remains 1 after the write
        check_cpuoff(1'b1);

        // Now test immediate clear
        inst_dest       = 16'h0004;
        reg_dest_val    = 16'h0000;  // cpuoff bit clear
        reg_dest_wr     = 1'b1;
        inst_bw         = 1'b0;

        #1;
        if (cpuoff !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff_immediate_write: cpuoff should be 0 immediately when r2_wr is active with cpuoff bit clear");
        end

        @(posedge mclk);
        @(negedge mclk);
        reg_dest_wr = 1'b0;
        inst_dest   = 16'h0000;

        check_cpuoff(1'b0);

        // =============================================
        // Test: status flags update via alu_stat_wr (reg_sr_wr)
        // =============================================
        $display("Test: status flags update via reg_sr_wr");

        // Clear r2 first
        clear_r2();
        check_status_flags(4'b0000);

        // Write only C flag via alu_stat_wr
        write_r2_sr_wr(4'b0001, 4'b0001); // new C=1, mask C only
        check_status_flags(4'b0001);

        // Write only Z flag
        write_r2_sr_wr(4'b0010, 4'b0010); // new Z=1, mask Z only
        check_status_flags(4'b0101); // C=1 (retained), Z=1

        // Write only N flag
        write_r2_sr_wr(4'b0100, 4'b0100); // new N=1, mask N only
        check_status_flags(4'b0111); // C=1, Z=1, N=1

        // Write only V flag
        write_r2_sr_wr(4'b1000, 4'b1000); // new V=1, mask V only
        check_status_flags(4'b1111); // all flags set

        // Clear all flags via alu_stat_wr
        write_r2_sr_wr(4'b0000, 4'b1111); // new all 0, mask all
        check_status_flags(4'b0000);

        // =============================================
        // Test: control bits via reg_sr_wr
        // =============================================
        $display("Test: control bits via reg_sr_wr");

        // Clear r2
        clear_r2();
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);

        // Write to r2 via reg_dest_wr to set all control bits
        write_r2(16'h00B8); // gie(bit3)=1, cpuoff(bit4)=1, oscoff(bit5)=1, scg1(bit7)=1
        check_gie(1'b1);
        check_cpuoff(1'b1);
        check_oscoff(1'b1);
        check_scg1(1'b1);

        // Clear r2
        clear_r2();
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);

        // =============================================
        // Test: reg_sr_clr clears all status and control bits
        // =============================================
        $display("Test: reg_sr_clr clears all bits");

        // Set all bits
        write_r2(16'h01FF);
        check_status_flags(4'b1111);
        check_gie(1'b1);
        check_cpuoff(1'b1);
        check_oscoff(1'b1);
        check_scg1(1'b1);

        // Clear via reg_sr_clr
        clear_r2();
        check_status_flags(4'b0000);
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);

        // =============================================
        // Test: Simultaneous control bits
        // =============================================
        $display("Test: simultaneous control bits");

        // Set only gie and scg1
        write_r2(16'h0088);
        check_gie(1'b1);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b1);

        // Set only cpuoff and oscoff
        write_r2(16'h0030);
        check_gie(1'b0);
        check_cpuoff(1'b1);
        check_oscoff(1'b1);
        check_scg1(1'b0);

        // All tests passed
        $display("PASS: [REQ_STATUS_OUTPUTS]");
        $finish;
    end

endmodule
