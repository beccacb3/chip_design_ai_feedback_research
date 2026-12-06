// Testbench for REQ_RESET: Verify all internal state initialization on reset
// DUT: ae18_core
// This testbench checks that upon reset assertion and release, all internal
// state elements are correctly initialized as per specification.

`timescale 1ns / 1ps

module tb_REQ_RESET;

    // DUT parameters (matching typical configuration)
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // Clock and reset
    reg clk_i;
    reg rst_i;

    // Instruction Wishbone interface
    wire [ISIZ-1:0] iwb_adr_o;
    wire [15:0]     iwb_dat_o;
    wire            iwb_stb_o;
    wire            iwb_we_o;
    wire [1:0]      iwb_sel_o;
    reg  [15:0]     iwb_dat_i;
    reg             iwb_ack_i;

    // Data Wishbone interface
    wire [DSIZ-1:0] dwb_adr_o;
    wire [7:0]      dwb_dat_o;
    wire            dwb_stb_o;
    wire            dwb_we_o;
    reg  [7:0]      dwb_dat_i;
    reg             dwb_ack_i;

    // Interrupt inputs
    reg  [1:0]      int_i;
    reg  [7:6]      inte_i;

    // Clock and reset outputs
    wire            wb_clk_o;
    wire            wb_rst_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .wb_clk_o   (wb_clk_o),
        .wb_rst_o   (wb_rst_o),
        .iwb_adr_o  (iwb_adr_o),
        .iwb_dat_o  (iwb_dat_o),
        .iwb_stb_o  (iwb_stb_o),
        .iwb_we_o   (iwb_we_o),
        .iwb_sel_o  (iwb_sel_o),
        .dwb_adr_o  (dwb_adr_o),
        .dwb_dat_o  (dwb_dat_o),
        .dwb_stb_o  (dwb_stb_o),
        .dwb_we_o   (dwb_we_o),
        .iwb_dat_i  (iwb_dat_i),
        .iwb_ack_i  (iwb_ack_i),
        .dwb_dat_i  (dwb_dat_i),
        .dwb_ack_i  (dwb_ack_i),
        .int_i      (int_i),
        .inte_i     (inte_i),
        .clk_i      (clk_i),
        .rst_i      (rst_i)
    );

    // Clock generation: 100MHz (10ns period)
    always #5 clk_i = ~clk_i;

    // Task to apply reset and check initialization
    task automatic apply_reset_and_check();
        integer i;
        begin
            // --- Scenario: reset_asserted ---
            // Drive reset synchronously: set rst_i just after posedge so DUT
            // samples it cleanly on the next posedge. Use a small delay to
            // avoid race with clock edge.
            @(posedge clk_i);
            #1;
            rst_i = 1'b1;
            int_i = 2'b00;
            inte_i = 2'b00;
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 1'b0;
            dwb_dat_i = 8'h00;
            dwb_ack_i = 1'b0;

            // Wait multiple clock cycles with reset active to ensure
            // internal reset state is fully propagated through any
            // reset synchronizer stages.
            repeat(10) @(posedge clk_i);
            // Sample outputs after a small delay from the posedge
            // to allow combinational and registered outputs to settle.
            #1;

            // Check that wb_rst_o is asserted (high) while internal reset is active
            if (wb_rst_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not asserted during reset");
            end

            // Check that instruction bus control signals are inactive during reset
            if (iwb_stb_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] iwb_stb_o not deasserted during reset");
            end
            if (iwb_we_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] iwb_we_o not deasserted during reset");
            end

            // Check that data bus control signals are inactive during reset
            if (dwb_stb_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] dwb_stb_o not deasserted during reset");
            end
            if (dwb_we_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] dwb_we_o not deasserted during reset");
            end

            // --- Scenario: reset_released ---
            // Release reset synchronously after posedge to avoid race
            @(posedge clk_i);
            #1;
            rst_i = 1'b0;

            // Wait for reset release to propagate through the DUT.
            // The DUT may have internal reset deassertion synchronizers.
            repeat(5) @(posedge clk_i);
            #1;

            // Check that wb_rst_o is deasserted after reset release
            if (wb_rst_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not deasserted after reset release");
            end

            // After reset, the core should start fetching from the reset vector.
            // The program counter should be initialized to the reset vector.
            // The FSM should be in a known state and the instruction fetch
            // pipeline should be initialized.

            // Check that instruction bus becomes active after reset.
            // The core should drive iwb_stb_o to fetch the first instruction.
            // Wait additional cycles for the core to start fetching.
            repeat(5) @(posedge clk_i);
            #1;

            // The core should be driving the instruction bus.
            // Check that iwb_stb_o is asserted (core is fetching).
            if (iwb_stb_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] iwb_stb_o not asserted after reset release - core not fetching");
            end

            // Check that iwb_we_o is deasserted (reading instruction).
            if (iwb_we_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] iwb_we_o asserted after reset - unexpected write to instruction memory");
            end

            // The reset vector address should be driven on iwb_adr_o.
            // According to the specification, the program counter is initialized
            // to a known reset value. We check that the address is valid (non-X).
            if (^iwb_adr_o === 1'bx) begin
                $fatal(1, "FAIL: [REQ_RESET] iwb_adr_o contains X after reset release");
            end

            // Check that data bus is inactive initially (no data access yet).
            if (dwb_stb_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] dwb_stb_o asserted unexpectedly after reset");
            end

            $display("PASS: [REQ_RESET]");
            $finish;
        end
    endtask

    // Initial block
    initial begin
        clk_i = 1'b0;
        rst_i = 1'b0;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;

        // Wait for initial stabilization before starting test
        repeat(5) @(posedge clk_i);

        // Apply reset and check initialization
        apply_reset_and_check();

        // Should not reach here
        $fatal(1, "FAIL: [REQ_RESET] Test did not complete properly");
    end

    // Timeout watchdog
    initial begin
        #1000000; // 1ms timeout
        $fatal(1, "FAIL: [REQ_RESET] Simulation timeout - test hung");
    end

endmodule
