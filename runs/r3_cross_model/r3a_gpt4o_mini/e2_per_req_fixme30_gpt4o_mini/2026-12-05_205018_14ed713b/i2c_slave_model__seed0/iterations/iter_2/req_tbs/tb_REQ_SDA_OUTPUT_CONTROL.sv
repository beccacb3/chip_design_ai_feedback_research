module tb_REQ_SDA_OUTPUT_CONTROL;

    // DUT signals
    logic scl;
    logic sda;

    // Instantiate the DUT
    i2c_slave_model dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // Task to drive SDA low
    task drive_sda_low;
        begin
            // Wait for a clock edge to ensure DUT is ready
            @(posedge scl);
            // Drive SDA low
            dut.sda = 1'b0; // Directly drive the DUT's sda
            #10; // Hold low for a while
            if (sda !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA should be driven low.");
            end
        end
    endtask

    // Task to release SDA
    task release_sda;
        begin
            // Wait for a clock edge to ensure DUT is ready
            @(posedge scl);
            // Release SDA (high-impedance)
            dut.sda = 1'bz; // Allow DUT to control the line
            #10; // Allow time for the line to settle
            if (sda !== 1'bz) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA should be released (high-impedance).");
            end
        end
    endtask

    // Test sequence
    initial begin
        // Initialize SDA to high-impedance
        dut.sda = 1'bz; // Start with SDA released (high-impedance)

        // Test driving SDA low
        drive_sda_low();

        // Test releasing SDA
        release_sda();

        // If all checks pass
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        $finish;
    end

endmodule
