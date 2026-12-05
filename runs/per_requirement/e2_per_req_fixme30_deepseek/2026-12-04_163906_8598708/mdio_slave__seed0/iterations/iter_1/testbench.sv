`timescale 1ns/1ps

module tb_REQ_RESET;
    // DUT interface signals
    logic reset;
    logic mdc;
    wire mdio;
    logic [4:0] dev_addr;
    logic [4:0] reg_addr;
    logic reg_read;
    logic reg_write;
    logic [15:0] reg_dout;
    logic [15:0] reg_din;

    // Testbench control
    logic mdio_drive;
    logic mdio_value;

    // Drive mdio: when mdio_drive is 1, drive value; else high-Z
    assign mdio = mdio_drive ? mdio_value : 1'bz;

    // DUT instantiation
    mdio_slave dut (
        .reset(reset),
        .mdc(mdc),
        .mdio(mdio),
        .dev_addr(dev_addr),
        .reg_addr(reg_addr),
        .reg_read(reg_read),
        .reg_write(reg_write),
        .reg_dout(reg_dout),
        .reg_din(reg_din)
    );

    // Clock generation
    initial begin
        mdc = 0;
        forever #5 mdc = ~mdc;
    end

    // Task to apply reset and check all internal state cleared
    task apply_reset_and_check(input string scenario);
        // Apply reset
        @(negedge mdc);
        reset = 1;
        @(posedge mdc);
        @(negedge mdc);
        reset = 0;
        @(posedge mdc);
        @(negedge mdc);

        // Release testbench drive on mdio before checking DUT output
        mdio_drive = 0;
        #1; // Allow bus to settle

        // Check outputs after reset
        if (reg_addr !== 5'b0)
            $fatal(1, "FAIL: [REQ_RESET] %s: reg_addr not cleared (got %0d)", scenario, reg_addr);
        if (reg_read !== 0)
            $fatal(1, "FAIL: [REQ_RESET] %s: reg_read not deasserted", scenario);
        if (reg_write !== 0)
            $fatal(1, "FAIL: [REQ_RESET] %s: reg_write not deasserted", scenario);
        if (reg_dout !== 16'b0)
            $fatal(1, "FAIL: [REQ_RESET] %s: reg_dout not cleared (got %0h)", scenario, reg_dout);
        // Check mdio is high-impedance (DUT not driving)
        if (mdio !== 1'bz)
            $fatal(1, "FAIL: [REQ_RESET] %s: mdio not high-impedance after reset", scenario);
    endtask

    // Task to set up a partial MDIO frame before reset
    task setup_partial_frame();
        // Drive some bits to set internal state
        @(negedge mdc);
        mdio_drive = 1;
        mdio_value = 1; // preamble bit
        repeat (32) begin
            @(posedge mdc);
            @(negedge mdc);
        end
        // Send start bits and opcode (write)
        mdio_value = 0; // start bit 0
        @(posedge mdc);
        @(negedge mdc);
        mdio_value = 1; // start bit 1
        @(posedge mdc);
        @(negedge mdc);
        mdio_value = 0; // opcode bit 0 (write)
        @(posedge mdc);
        @(negedge mdc);
        mdio_value = 1; // opcode bit 1 (write)
        @(posedge mdc);
        @(negedge mdc);
        // Send PHY address (matching dev_addr)
        dev_addr = 5'b10101;
        for (int i = 4; i >= 0; i--) begin
            mdio_value = dev_addr[i];
            @(posedge mdc);
            @(negedge mdc);
        end
        // Send register address
        for (int i = 4; i >= 0; i--) begin
            mdio_value = 1'b0;
            @(posedge mdc);
            @(negedge mdc);
        end
        // Send some data bits
        for (int i = 15; i >= 0; i--) begin
            mdio_value = 1'b1;
            @(posedge mdc);
            @(negedge mdc);
        end
        mdio_drive = 0;
    endtask

    // Scenario 1: reset_active - reset with no prior activity
    initial begin
        // Initialize
        reset = 0;
        mdio_drive = 0;
        mdio_value = 0;
        dev_addr = 5'b0;
        reg_din = 16'h0;

        // Wait for clock
        @(posedge mdc);
        @(negedge mdc);

        // Apply reset and check
        apply_reset_and_check("reset_active");

        // Scenario 2: reset_active_mdio_high - reset while mdio is driven high
        // Drive mdio high
        mdio_drive = 1;
        mdio_value = 1;
        @(posedge mdc);
        @(negedge mdc);

        // Apply reset
        apply_reset_and_check("reset_active_mdio_high");

        // Scenario 3: reset_active_mdio_low - reset while mdio is driven low
        // Drive mdio low
        mdio_value = 0;
        @(posedge mdc);
        @(negedge mdc);

        // Apply reset
        apply_reset_and_check("reset_active_mdio_low");

        // Scenario 4: reset during active frame (partial frame)
        // Set up a partial frame to put DUT in non-idle state
        setup_partial_frame();
        @(posedge mdc);
        @(negedge mdc);

        // Apply reset during active frame
        apply_reset_and_check("reset_active_during_frame");

        // All checks passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
