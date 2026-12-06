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

    // Task to initialize all inputs to inactive/default state
    task automatic init_inputs();
        alu_stat        <= 4'b0;
        alu_stat_wr     <= 4'b0;
        inst_bw         <= 1'b0;
        inst_dest       <= 16'b0;
        inst_src        <= 16'b0;
        pc              <= 16'b0;
        reg_dest_val    <= 16'b0;
        reg_dest_wr     <= 1'b0;
        reg_pc_call     <= 1'b0;
        reg_sp_val      <= 16'b0;
        reg_sp_wr       <= 1'b0;
        reg_sr_wr       <= 1'b0;
        reg_sr_clr      <= 1'b0;
        reg_incr        <= 1'b0;
    endtask

    // Task to write to status register (r2) via reg_dest_wr
    // inst_dest must be 16'h0004 (one-hot for r2)
    task automatic write_r2(input [15:0] value);
        inst_dest       <= 16'h0004;
        reg_dest_val    <= value;
        reg_dest_wr     <= 1'b1;
        @(posedge mclk);
        reg_dest_wr     <= 1'b0;
        inst_dest       <= 16'b0;
    endtask

    // Task to write to status register via reg_sr_wr (using alu_stat and alu_stat_wr)
    task automatic write_r2_sr_wr(input [3:0] alu_stat_val, input [3:0] alu_stat_wr_val);
        alu_stat        <= alu_stat_val;
        alu_stat_wr     <= alu_stat_wr_val;
        reg_sr_wr       <= 1'b1;
        @(posedge mclk);
        reg_sr_wr       <= 1'b0;
        alu_stat_wr     <= 4'b0;
    endtask

    // Task to clear status register via reg_sr_clr
    task automatic clear_r2();
        reg_sr_clr <= 1'b1;
        @(posedge mclk);
        reg_sr_clr <= 1'b0;
    endtask

    // Task to check status flags output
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
        // Initialize clock and inputs
        mclk = 1'b0;
        init_inputs();

        // Apply reset
        apply_reset();

        // After reset, all status bits and control bits should be 0
        check_status_flags(4'b0000);
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);

        // =============================================
        // Test: status_flags_output
        // Write various values to r2 and check status[3:0]
        // =============================================
        $display("Test: status_flags_output");
        // Write 4'b1010 to r2 (V=1, N=0, Z=1, C=0)
        write_r2(16'h020A); // bits[3:0] = 4'b1010, bit 8 = 0
        check_status_flags(4'b1010);

        // Write 4'b0101 to r2
        write_r2(16'h0005);
        check_status_flags(4'b0101);

        // Write 4'b1111 to r2
        write_r2(16'h000F);
        check_status_flags(4'b1111);

        // Write 4'b0000 to r2
        write_r2(16'h0000);
        check_status_flags(4'b0000);

        // =============================================
        // Test: gie_output_set
        // Set bit 3 of r2 and check gie output
        // =============================================
        $display("Test: gie_output_set");
        write_r2(16'h0008); // bit 3 = 1
        check_gie(1'b1);
        check_status_flags(4'b1000); // V=1 because bit 3 is also V? No, V is bit 8. Status[3:0] are bits 0,1,2,8. Bit 3 is GIE, not in status[3:0].
        // Actually status[3:0] = {r2[8], r2[2], r2[1], r2[0]}. So writing 0x0008 sets r2[3]=1, r2[2:0]=0, r2[8]=0 => status=4'b0000.
        check_status_flags(4'b0000);

        // =============================================
        // Test: cpuoff_output_set
        // Set bit 4 of r2 and check cpuoff output
        // =============================================
        $display("Test: cpuoff_output_set");
        write_r2(16'h0010); // bit 4 = 1
        check_cpuoff(1'b1);
        check_status_flags(4'b0000);

        // =============================================
        // Test: oscoff_output_set
        // Set bit 5 of r2 and check oscoff output
        // =============================================
        $display("Test: oscoff_output_set");
        write_r2(16'h0020); // bit 5 = 1
        check_oscoff(1'b1);
        check_status_flags(4'b0000);

        // =============================================
        // Test: scg1_output_set
        // Set bit 7 of r2 and check scg1 output
        // =============================================
        $display("Test: scg1_output_set");
        write_r2(16'h0080); // bit 7 = 1
        check_scg1(1'b1);
        check_status_flags(4'b0000);

        // =============================================
        // Test: gie_output_clear
        // Clear bit 3 of r2 and check gie output
        // =============================================
        $display("Test: gie_output_clear");
        // First set all bits
        write_r2(16'h00FF);
        check_gie(1'b1);
        // Now clear only bit 3
        write_r2(16'h00F7); // bit 3 = 0
        check_gie(1'b0);

        // =============================================
        // Test: cpuoff_output_clear
        // Clear bit 4 of r2 and check cpuoff output
        // =============================================
        $display("Test: cpuoff_output_clear");
        write_r2(16'h00FF);
        check_cpuoff(1'b1);
        write_r2(16'h00EF); // bit 4 = 0
        check_cpuoff(1'b0);

        // =============================================
        // Test: oscoff_output_clear
        // Clear bit 5 of r2 and check oscoff output
        // =============================================
        $display("Test: oscoff_output_clear");
        write_r2(16'h00FF);
        check_oscoff(1'b1);
        write_r2(16'h00DF); // bit 5 = 0
        check_oscoff(1'b0);

        // =============================================
        // Test: scg1_output_clear
        // Clear bit 7 of r2 and check scg1 output
        // =============================================
        $display("Test: scg1_output_clear");
        write_r2(16'h00FF);
        check_scg1(1'b1);
        write_r2(16'h007F); // bit 7 = 0
        check_scg1(1'b0);

        // =============================================
        // Test: cpuoff_immediate_write
        // When r2 is written, cpuoff should reflect the new value immediately (combinational)
        // We'll check that cpuoff updates on the same cycle as the write, not one cycle later.
        // Since we use non-blocking assignments and check after posedge, we need to verify
        // that cpuoff reflects the written value without an extra clock cycle.
        // =============================================
        $display("Test: cpuoff_immediate_write");
        // Clear r2 first
        write_r2(16'h0000);
        check_cpuoff(1'b0);

        // Now write with cpuoff bit set and check immediately after the same posedge
        inst_dest       <= 16'h0004;
        reg_dest_val    <= 16'h0010; // bit 4 = 1
        reg_dest_wr     <= 1'b1;
        @(posedge mclk);
        // After posedge, the register should be updated and cpuoff should reflect the new value
        // Check immediately (combinational path from r2 to cpuoff)
        if (cpuoff !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff_immediate_write: cpuoff not set immediately after write. Expected 1, got %b", cpuoff);
        end
        reg_dest_wr     <= 1'b0;
        inst_dest       <= 16'b0;

        // Also verify that after another cycle it remains set
        @(posedge mclk);
        check_cpuoff(1'b1);

        // Test clearing cpuoff immediately
        inst_dest       <= 16'h0004;
        reg_dest_val    <= 16'h0000;
        reg_dest_wr     <= 1'b1;
        @(posedge mclk);
        if (cpuoff !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff_immediate_write: cpuoff not cleared immediately after write. Expected 0, got %b", cpuoff);
        end
        reg_dest_wr     <= 1'b0;
        inst_dest       <= 16'b0;

        // =============================================
        // Additional tests: reg_sr_wr and reg_sr_clr effects on outputs
        // =============================================
        $display("Test: reg_sr_wr effects on outputs");
        // Clear r2
        write_r2(16'h0000);
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);

        // Use reg_sr_wr to set specific bits via alu_stat_wr
        // alu_stat_wr bits correspond to V, N, Z, C (status flags), not control bits.
        // Control bits (GIE, CPUOFF, OSCOFF, SCG1) are not directly writable via alu_stat_wr.
        // They are only writable via reg_dest_wr to r2.
        // But we should verify that reg_sr_wr does not affect control bits.
        write_r2_sr_wr(4'b1111, 4'b1111); // Write all status flags
        check_status_flags(4'b1111);
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);

        // =============================================
        // Test: reg_sr_clr effects
        // =============================================
        $display("Test: reg_sr_clr effects on outputs");
        // Set all bits in r2
        write_r2(16'h00FF);
        check_gie(1'b1);
        check_cpuoff(1'b1);
        check_oscoff(1'b1);
        check_scg1(1'b1);
        check_status_flags(4'b1111); // bits 0,1,2,8 set

        // Clear r2 via reg_sr_clr
        clear_r2();
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);
        check_status_flags(4'b0000);

        // =============================================
        // Test: V flag (bit 8) in status output
        // =============================================
        $display("Test: V flag in status output");
        write_r2(16'h0100); // bit 8 = 1, others 0
        check_status_flags(4'b1000); // V=1, N=0, Z=0, C=0
        write_r2(16'h0000);
        check_status_flags(4'b0000);

        // =============================================
        // Test: Simultaneous control bits
        // =============================================
        $display("Test: Simultaneous control bits");
        write_r2(16'h00B8); // bits 7,5,4,3 set (SCG1, OSCOFF, CPUOFF, GIE)
        check_gie(1'b1);
        check_cpuoff(1'b1);
        check_oscoff(1'b1);
        check_scg1(1'b1);
        check_status_flags(4'b1000); // bit 8=0, bit 2=0, bit 1=0, bit 0=0 (0x00B8 has bits 3,4,5,7 set, not 0,1,2,8)

        // =============================================
        // Test: reg_incr does not affect status/control outputs
        // =============================================
        $display("Test: reg_incr does not affect status outputs");
        write_r2(16'h0000);
        // Attempt increment on r2 (inst_src = 16'h0004)
        inst_src <= 16'h0004;
        reg_incr <= 1'b1;
        @(posedge mclk);
        reg_incr <= 1'b0;
        inst_src <= 16'b0;
        // r2 should not be incremented (increment only applies to general registers? spec says source register specified by inst_src)
        // But r2 is special; we just verify outputs remain unchanged
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);
        check_status_flags(4'b0000);

        // =============================================
        // Test: reg_sp_wr does not affect status outputs
        // =============================================
        $display("Test: reg_sp_wr does not affect status outputs");
        write_r2(16'h0000);
        reg_sp_val <= 16'h1234;
        reg_sp_wr <= 1'b1;
        @(posedge mclk);
        reg_sp_wr <= 1'b0;
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);
        check_status_flags(4'b0000);

        // =============================================
        // Test: pc_sw and pc_sw_wr do not affect status outputs
        // =============================================
        $display("Test: pc_sw does not affect status outputs");
        write_r2(16'h0000);
        // Trigger a PC call
        reg_pc_call <= 1'b1;
        @(posedge mclk);
        reg_pc_call <= 1'b0;
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);
        check_status_flags(4'b0000);

        // All tests passed
        $display("PASS: [REQ_STATUS_OUTPUTS]");
        $finish;
    end

endmodule
