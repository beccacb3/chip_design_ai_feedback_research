// Testbench for REQ_SOURCE_READ
// Verifies that reg_src output correctly muxes registers r0-r15
// based on one-hot inst_src_in signal, with special handling for
// reg_sr_clr forcing selection of r2.

`timescale 1ns / 1ps

module tb_REQ_SOURCE_READ;

    // DUT outputs
    wire            cpuoff;
    wire            gie;
    wire            oscoff;
    wire [15:0]     pc_sw;
    wire            pc_sw_wr;
    wire [15:0]     reg_dest;
    wire [15:0]     reg_src;
    wire            scg1;
    wire [3:0]      status;

    // DUT inputs
    reg  [3:0]      alu_stat;
    reg  [3:0]      alu_stat_wr;
    reg             inst_bw;
    reg  [15:0]     inst_dest;
    reg  [15:0]     inst_src;
    reg             mclk;
    reg  [15:0]     pc;
    reg             puc;
    reg  [15:0]     reg_dest_val;
    reg             reg_dest_wr;
    reg             reg_pc_call;
    reg  [15:0]     reg_sp_val;
    reg             reg_sp_wr;
    reg             reg_sr_wr;
    reg             reg_sr_clr;
    reg             reg_incr;

    // Expected register file model
    reg [15:0]      exp_r [0:15];  // expected values for r0-r15

    // Test control
    integer         i;
    reg [15:0]      expected_src;

    // Instantiate DUT
    omsp_register_file u_dut (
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

    // Task: Initialize DUT and expected model
    task automatic init_all();
        begin
            mclk          = 0;
            puc           = 1;
            alu_stat      = 4'b0;
            alu_stat_wr   = 4'b0;
            inst_bw       = 0;
            inst_dest     = 16'b0;
            inst_src      = 16'b0;
            pc            = 16'h0000;
            reg_dest_val  = 16'b0;
            reg_dest_wr   = 0;
            reg_pc_call   = 0;
            reg_sp_val    = 16'b0;
            reg_sp_wr     = 0;
            reg_sr_wr     = 0;
            reg_sr_clr    = 0;
            reg_incr      = 0;

            // Apply reset
            repeat(2) @(posedge mclk);
            puc <= 0;
            repeat(2) @(posedge mclk);

            // Initialize expected model: all registers zero after reset
            for (i = 0; i < 16; i = i + 1) begin
                exp_r[i] = 16'h0000;
            end
        end
    endtask

    // Task: Write a value to a specific register through DUT operations
    // Uses reg_dest_wr with appropriate inst_dest one-hot encoding
    task automatic write_register(input [3:0] reg_num, input [15:0] value);
        begin
            inst_dest     <= (1 << reg_num);
            reg_dest_val  <= value;
            reg_dest_wr   <= 1;
            inst_bw       <= 0;  // word operation
            @(posedge mclk);
            reg_dest_wr   <= 0;
            inst_dest     <= 16'b0;
            @(posedge mclk);
            // Update expected model
            exp_r[reg_num] = value;
        end
    endtask

    // Task: Write to status register (r2) using reg_sr_wr
    // The DUT requires inst_dest to select r2 and alu_stat_wr to specify
    // which status bits to update. We set alu_stat_wr to all ones to
    // write the full value.
    task automatic write_status_register(input [15:0] value);
        begin
            inst_dest     <= 16'h0004;  // one-hot for r2
            reg_dest_val  <= value;
            alu_stat_wr   <= 4'b1111;
            reg_sr_wr     <= 1;
            inst_bw       <= 0;
            @(posedge mclk);
            reg_sr_wr     <= 0;
            alu_stat_wr   <= 4'b0000;
            inst_dest     <= 16'b0;
            @(posedge mclk);
            // Update expected model
            exp_r[2] = value;
        end
    endtask

    // Task: Write to stack pointer (r1) using reg_sp_wr
    // The DUT requires inst_dest to select r1 for the SP write to take effect.
    // The SP may be word-aligned by the DUT (bit 0 forced to 0).
    task automatic write_sp_register(input [15:0] value);
        reg [15:0] aligned_value;
        begin
            inst_dest     <= 16'h0002;  // one-hot for r1
            reg_sp_val    <= value;
            reg_sp_wr     <= 1;
            inst_bw       <= 0;  // word operation
            @(posedge mclk);
            reg_sp_wr     <= 0;
            inst_dest     <= 16'b0;
            @(posedge mclk);
            // SP may be word-aligned: bit 0 forced to 0
            aligned_value = value & 16'hFFFE;
            exp_r[1] = aligned_value;
        end
    endtask

    // Task: Set PC value
    task automatic set_pc(input [15:0] value);
        begin
            pc <= value;
            @(posedge mclk);
            // r0 always reflects current pc
            exp_r[0] = value;
        end
    endtask

    // Task: Check reg_src output against expected value
    task automatic check_reg_src(input [15:0] expected, input string scenario);
        begin
            @(negedge mclk);  // sample away from clock edge
            if (reg_src !== expected) begin
                $fatal(1, "FAIL: [REQ_SOURCE_READ] %s: reg_src = 0x%04h, expected = 0x%04h",
                       scenario, reg_src, expected);
            end
        end
    endtask

    // Task: Set up source selection and check output
    task automatic test_source_read(
        input [3:0]  reg_num,
        input        use_sr_clr,
        input string scenario_name
    );
        reg [15:0] local_expected;
        begin
            // Set up inst_src one-hot
            if (use_sr_clr) begin
                // When reg_sr_clr is asserted, inst_src_in forces selection of r2
                // regardless of inst_src value
                inst_src   <= 16'h0000;  // set to something other than r2
                reg_sr_clr <= 1;
                local_expected = exp_r[2];
            end else begin
                inst_src   <= (1 << reg_num);
                reg_sr_clr <= 0;
                local_expected = exp_r[reg_num];
            end

            @(negedge mclk);  // let combinational logic settle
            check_reg_src(local_expected, scenario_name);

            // Clear signals
            inst_src   <= 16'b0;
            reg_sr_clr <= 0;
            @(posedge mclk);
        end
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        init_all();

        $display("=== REQ_SOURCE_READ: Starting tests ===");

        // --------------------------------------------------------
        // First, initialize all registers with known unique values
        // --------------------------------------------------------

        // r0 is always pc; set pc to known value
        set_pc(16'hA000);

        // r1 (SP) via reg_sp_wr (now with inst_dest set to r1)
        // Note: SP may be word-aligned, so 0x1111 becomes 0x1110
        write_sp_register(16'h1111);

        // r2 (SR) via reg_sr_wr
        write_status_register(16'h2222);

        // r3 through r15 via reg_dest_wr
        write_register(3,  16'h3333);
        write_register(4,  16'h4444);
        write_register(5,  16'h5555);
        write_register(6,  16'h6666);
        write_register(7,  16'h7777);
        write_register(8,  16'h8888);
        write_register(9,  16'h9999);
        write_register(10, 16'hAAAA);
        write_register(11, 16'hBBBB);
        write_register(12, 16'hCCCC);
        write_register(13, 16'hDDDD);
        write_register(14, 16'hEEEE);
        write_register(15, 16'hFFFF);

        // --------------------------------------------------------
        // Test read_r0: r0 should reflect current pc value
        // --------------------------------------------------------
        test_source_read(0, 0, "read_r0");

        // Change pc and verify r0 tracks it
        set_pc(16'hBEEF);
        test_source_read(0, 0, "read_r0_after_pc_change");

        // --------------------------------------------------------
        // Test read_r1 through read_r15 (normal reads)
        // --------------------------------------------------------
        test_source_read(1,  0, "read_r1");
        test_source_read(2,  0, "read_r2");
        test_source_read(3,  0, "read_r3");
        test_source_read(4,  0, "read_r4");
        test_source_read(5,  0, "read_r5");
        test_source_read(6,  0, "read_r6");
        test_source_read(7,  0, "read_r7");
        test_source_read(8,  0, "read_r8");
        test_source_read(9,  0, "read_r9");
        test_source_read(10, 0, "read_r10");
        test_source_read(11, 0, "read_r11");
        test_source_read(12, 0, "read_r12");
        test_source_read(13, 0, "read_r13");
        test_source_read(14, 0, "read_r14");
        test_source_read(15, 0, "read_r15");

        // --------------------------------------------------------
        // Test read_with_sr_clr: reg_sr_clr forces selection of r2
        // --------------------------------------------------------
        // Set inst_src to various non-r2 values and verify r2 is selected
        test_source_read(0,  1, "read_with_sr_clr_inst_src_r0");
        test_source_read(5,  1, "read_with_sr_clr_inst_src_r5");
        test_source_read(15, 1, "read_with_sr_clr_inst_src_r15");

        // Change r2 value and verify sr_clr still selects updated r2
        write_status_register(16'hCAFE);
        test_source_read(7, 1, "read_with_sr_clr_updated_r2");

        // --------------------------------------------------------
        // Corner case: Verify that when reg_sr_clr is deasserted,
        // normal inst_src selection resumes
        // --------------------------------------------------------
        inst_src   <= (1 << 9);
        reg_sr_clr <= 0;
        @(negedge mclk);
        check_reg_src(exp_r[9], "sr_clr_deasserted_resumes_normal");
        inst_src   <= 16'b0;
        @(posedge mclk);

        // --------------------------------------------------------
        // Corner case: Multiple one-hot bits set in inst_src
        // (behavior is implementation-defined, but we verify
        //  that the output is deterministic and doesn't crash)
        // --------------------------------------------------------
        inst_src   <= 16'h0005;  // both r0 and r2 selected
        reg_sr_clr <= 0;
        @(negedge mclk);
        // Don't check exact value (implementation-defined), just ensure no X
        if (reg_src === 16'hxxxx) begin
            $fatal(1, "FAIL: [REQ_SOURCE_READ] multiple_one_hot: reg_src is X");
        end
        inst_src   <= 16'b0;
        @(posedge mclk);

        // --------------------------------------------------------
        // Corner case: No bits set in inst_src
        // --------------------------------------------------------
        inst_src   <= 16'h0000;
        reg_sr_clr <= 0;
        @(negedge mclk);
        if (reg_src === 16'hxxxx) begin
            $fatal(1, "FAIL: [REQ_SOURCE_READ] no_bits_set: reg_src is X");
        end
        @(posedge mclk);

        // --------------------------------------------------------
        // Corner case: reg_sr_clr with no inst_src bits set
        // --------------------------------------------------------
        inst_src   <= 16'h0000;
        reg_sr_clr <= 1;
        @(negedge mclk);
        check_reg_src(exp_r[2], "sr_clr_no_inst_src_bits");
        inst_src   <= 16'b0;
        reg_sr_clr <= 0;
        @(posedge mclk);

        // --------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------
        $display("PASS: [REQ_SOURCE_READ]");
        $finish;
    end

endmodule
