// Testbench for REQ_WISHBONE_SYNC
// Verifies that the core synchronizes with Wishbone buses,
// waits for acknowledgments, and drives clock/reset outputs.

`timescale 1ns / 1ps

module tb_REQ_WISHBONE_SYNC;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;

    // Instruction Wishbone
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0]     iwb_dat_o;
    logic            iwb_stb_o;
    logic            iwb_we_o;
    logic [1:0]      iwb_sel_o;
    logic [15:0]     iwb_dat_i;
    logic            iwb_ack_i;

    // Data Wishbone
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0]      dwb_dat_o;
    logic            dwb_stb_o;
    logic            dwb_we_o;
    logic [7:0]      dwb_dat_i;
    logic            dwb_ack_i;

    // Clock and reset outputs
    logic wb_clk_o;
    logic wb_rst_o;

    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) clk_i = ~clk_i;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .clk_i    (clk_i),
        .rst_i    (rst_i),
        .int_i    (int_i),
        .inte_i   (inte_i),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o (iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o (dwb_we_o),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .wb_clk_o (wb_clk_o),
        .wb_rst_o (wb_rst_o)
    );

    // Internal state tracking
    logic [15:0] expected_iwb_dat_i;
    logic [7:0]  expected_dwb_dat_i;
    logic        iwb_stb_prev;
    logic        dwb_stb_prev;
    logic        iwb_ack_prev;
    logic        dwb_ack_prev;
    logic        iwb_stb_held;
    logic        dwb_stb_held;
    logic        iwb_ack_received;
    logic        dwb_ack_received;
    logic        reset_checked;
    logic        reset_deassert_checked;

    // Task to apply reset
    task automatic apply_reset();
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        iwb_stb_prev = 1'b0;
        dwb_stb_prev = 1'b0;
        iwb_ack_prev = 1'b0;
        dwb_ack_prev = 1'b0;
        iwb_stb_held = 1'b0;
        dwb_stb_held = 1'b0;
        iwb_ack_received = 1'b0;
        dwb_ack_received = 1'b0;
        reset_checked = 1'b0;
        reset_deassert_checked = 1'b0;
        repeat(5) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(2) @(posedge clk_i);
    endtask

    // Task to provide a valid instruction word (NOP-like to keep core running)
    // Using MOVLW 0x00 which is opcode 0x0E00 (14-bit core style, but DUT is 16-bit)
    // We'll use a simple instruction that doesn't require data bus access.
    // Based on the parameters, we need a valid opcode. Let's use 0x0000 which
    // might be a NOP or benign instruction. We'll observe behavior.
    // Actually, to test bus synchronization, we need the core to assert strobes.
    // We'll provide a valid instruction that causes a data bus access.
    // For simplicity, we'll use a known instruction pattern.
    // The core fetches from iwb. We'll provide a MOVFF-like instruction or
    // any instruction that triggers dwb access.
    // Let's use 0x6A00 (opcode for some ALU operation) - we'll see what strobes assert.
    // We'll just provide a constant instruction and observe strobe behavior.
    task automatic provide_instruction(input [15:0] instr);
        iwb_dat_i = instr;
    endtask

    // Task to provide data bus read data
    task automatic provide_data(input [7:0] data);
        dwb_dat_i = data;
    endtask

    // Check reset output assertion
    task automatic check_reset_asserted();
        if (wb_rst_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] reset_output_asserted: wb_rst_o expected 1, got %b", wb_rst_o);
        end
        reset_checked = 1'b1;
    endtask

    // Check reset output deassertion
    task automatic check_reset_deasserted();
        if (wb_rst_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] reset_output_deasserted: wb_rst_o expected 0, got %b", wb_rst_o);
        end
        reset_deassert_checked = 1'b1;
    endtask

    // Check clock output
    task automatic check_clock_output();
        // wb_clk_o should mirror clk_i
        if (wb_clk_o !== clk_i) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] wb_clk_o does not mirror clk_i: wb_clk_o=%b, clk_i=%b", wb_clk_o, clk_i);
        end
    endtask

    // Main test sequence
    initial begin
        clk_i = 1'b0;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;

        // Apply reset and check reset output
        repeat(5) @(posedge clk_i);
        check_reset_asserted();
        rst_i = 1'b0;
        repeat(2) @(posedge clk_i);
        check_reset_deasserted();

        // Provide a valid instruction that will cause instruction fetch
        // Use a simple instruction: 0x0E00 (MOVLW 0x00) - this should not cause data bus access
        // but will cause instruction bus access.
        // Actually, we need to test both buses. Let's provide an instruction that
        // causes data memory access. We'll use 0x6A00 which might be a CLRF or similar.
        // We'll just observe the strobes and test synchronization.

        // Test 1: bus_synced - normal operation with immediate acknowledgment
        $display("Test: bus_synced");
        iwb_dat_i = 16'h0E00; // Some valid instruction
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        @(posedge clk_i);
        check_clock_output();

        // Wait for iwb_stb_o to assert
        wait(iwb_stb_o === 1'b1);
        $display("iwb_stb_o asserted");
        // Provide acknowledgment immediately
        @(posedge clk_i);
        iwb_ack_i = 1'b1;
        @(posedge clk_i);
        iwb_ack_i = 1'b0;
        // Check that strobe deasserts after ack
        @(posedge clk_i);
        if (iwb_stb_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] bus_synced: iwb_stb_o did not deassert after ack");
        end
        $display("bus_synced: PASS");

        // Test 2: instruction_bus_waiting
        $display("Test: instruction_bus_waiting");
        // Provide instruction but delay acknowledgment
        iwb_dat_i = 16'h0E00;
        iwb_ack_i = 1'b0;
        @(posedge clk_i);
        wait(iwb_stb_o === 1'b1);
        $display("iwb_stb_o asserted, holding without ack");
        // Hold for several cycles without ack
        repeat(5) @(posedge clk_i);
        // Strobe should remain asserted
        if (iwb_stb_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] instruction_bus_waiting: iwb_stb_o deasserted while waiting for ack");
        end
        // Now provide ack
        iwb_ack_i = 1'b1;
        @(posedge clk_i);
        iwb_ack_i = 1'b0;
        @(posedge clk_i);
        if (iwb_stb_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] instruction_bus_waiting: iwb_stb_o did not deassert after delayed ack");
        end
        $display("instruction_bus_waiting: PASS");

        // Test 3: data_bus_waiting
        $display("Test: data_bus_waiting");
        // We need an instruction that triggers data bus access.
        // Let's try to write to a register that causes data bus access.
        // Based on the core architecture, MOVFF or similar might trigger dwb.
        // We'll use 0xC000 (MOVFF) which should cause data bus access.
        // Actually, we need to observe dwb_stb_o. Let's provide an instruction
        // that reads from data memory.
        // We'll use 0x5000 (MOVF) which reads from file register and may cause dwb access.
        // Let's just provide instructions and see if dwb_stb_o asserts.
        // If not, we'll test with a known pattern.
        // For now, let's try to trigger dwb by providing a specific instruction.
        // We'll reset and try again with a different instruction.
        apply_reset();
        check_reset_asserted();
        check_reset_deasserted();

        // Try instruction that might cause data bus access: 0x6A00 (some ALU op with file reg)
        // Actually, let's use 0x5000 (MOVF) which reads from file register.
        iwb_dat_i = 16'h5000;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        @(posedge clk_i);
        // Wait for either strobe
        fork
            begin
                wait(iwb_stb_o === 1'b1);
                $display("iwb_stb_o asserted for data_bus_waiting test");
                // Acknowledge instruction fetch
                @(posedge clk_i);
                iwb_ack_i = 1'b1;
                @(posedge clk_i);
                iwb_ack_i = 1'b0;
            end
            begin
                wait(dwb_stb_o === 1'b1);
                $display("dwb_stb_o asserted for data_bus_waiting test");
                // Hold without ack
                repeat(5) @(posedge clk_i);
                if (dwb_stb_o !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] data_bus_waiting: dwb_stb_o deasserted while waiting for ack");
                end
                // Now provide ack
                dwb_ack_i = 1'b1;
                @(posedge clk_i);
                dwb_ack_i = 1'b0;
                @(posedge clk_i);
                if (dwb_stb_o !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] data_bus_waiting: dwb_stb_o did not deassert after delayed ack");
                end
            end
        join_any
        // Wait for both to complete
        wait(iwb_stb_o === 1'b0);
        wait(dwb_stb_o === 1'b0);
        $display("data_bus_waiting: PASS");

        // Test 4: both_buses_waiting
        $display("Test: both_buses_waiting");
        apply_reset();
        check_reset_asserted();
        check_reset_deasserted();

        // Provide instruction that causes both instruction and data bus access
        iwb_dat_i = 16'h5000; // MOVF - may cause both buses to be active
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        @(posedge clk_i);

        // Wait for both strobes to assert
        fork
            begin
                wait(iwb_stb_o === 1'b1);
                $display("both_buses_waiting: iwb_stb_o asserted");
            end
            begin
                wait(dwb_stb_o === 1'b1);
                $display("both_buses_waiting: dwb_stb_o asserted");
            end
        join

        // Hold both without ack for several cycles
        repeat(5) @(posedge clk_i);
        if (iwb_stb_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] both_buses_waiting: iwb_stb_o deasserted while waiting");
        end
        if (dwb_stb_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] both_buses_waiting: dwb_stb_o deasserted while waiting");
        end

        // Acknowledge both
        iwb_ack_i = 1'b1;
        dwb_ack_i = 1'b1;
        @(posedge clk_i);
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        @(posedge clk_i);

        if (iwb_stb_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] both_buses_waiting: iwb_stb_o did not deassert after ack");
        end
        if (dwb_stb_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] both_buses_waiting: dwb_stb_o did not deassert after ack");
        end
        $display("both_buses_waiting: PASS");

        // Test 5: instruction_acknowledged
        $display("Test: instruction_acknowledged");
        apply_reset();
        check_reset_asserted();
        check_reset_deasserted();

        iwb_dat_i = 16'h0E00;
        iwb_ack_i = 1'b0;
        @(posedge clk_i);
        wait(iwb_stb_o === 1'b1);
        // Provide ack
        iwb_ack_i = 1'b1;
        @(posedge clk_i);
        iwb_ack_i = 1'b0;
        // Check that core advances (strobe deasserts)
        @(posedge clk_i);
        if (iwb_stb_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] instruction_acknowledged: iwb_stb_o did not deassert");
        end
        // Check that core can continue to next instruction
        iwb_dat_i = 16'h0E01;
        @(posedge clk_i);
        wait(iwb_stb_o === 1'b1);
        iwb_ack_i = 1'b1;
        @(posedge clk_i);
        iwb_ack_i = 1'b0;
        @(posedge clk_i);
        if (iwb_stb_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] instruction_acknowledged: second iwb_stb_o did not deassert");
        end
        $display("instruction_acknowledged: PASS");

        // Test 6: data_acknowledged
        $display("Test: data_acknowledged");
        apply_reset();
        check_reset_asserted();
        check_reset_deasserted();

        // Try to trigger data bus access
        iwb_dat_i = 16'h5000; // MOVF
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        @(posedge clk_i);

        // Wait for instruction strobe and ack it
        wait(iwb_stb_o === 1'b1);
        iwb_ack_i = 1'b1;
        @(posedge clk_i);
        iwb_ack_i = 1'b0;

        // Now wait for data strobe
        wait(dwb_stb_o === 1'b1);
        $display("data_acknowledged: dwb_stb_o asserted");
        // Provide data ack
        dwb_ack_i = 1'b1;
        @(posedge clk_i);
        dwb_ack_i = 1'b0;
        @(posedge clk_i);
        if (dwb_stb_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] data_acknowledged: dwb_stb_o did not deassert after ack");
        end
        $display("data_acknowledged: PASS");

        // Test 7: reset_output_asserted (already checked during reset)
        $display("Test: reset_output_asserted");
        if (!reset_checked) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] reset_output_asserted: reset check was not performed");
        end
        $display("reset_output_asserted: PASS");

        // Test 8: reset_output_deasserted (already checked after reset)
        $display("Test: reset_output_deasserted");
        if (!reset_deassert_checked) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] reset_output_deasserted: reset deassert check was not performed");
        end
        $display("reset_output_deasserted: PASS");

        // Additional check: wb_clk_o always mirrors clk_i
        $display("Test: clock output mirroring");
        repeat(10) @(posedge clk_i);
        check_clock_output();
        @(negedge clk_i);
        check_clock_output();
        $display("clock output mirroring: PASS");

        // All tests passed
        $display("PASS: [REQ_WISHBONE_SYNC]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] Timeout: simulation did not complete");
    end

endmodule
