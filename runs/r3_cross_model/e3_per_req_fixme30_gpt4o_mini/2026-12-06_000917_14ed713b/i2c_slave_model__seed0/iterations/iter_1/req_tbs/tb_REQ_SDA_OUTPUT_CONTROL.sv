module tb_REQ_SDA_OUTPUT_CONTROL;

    // DUT signals
    logic scl;
    logic sda;
    logic sda_drive; // Control signal for driving SDA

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

    // Continuous assignment for SDA based on control signal
    assign sda = (sda_drive) ? 1'bz : 1'b0; // Drive low or high-impedance

    // Task to drive SDA low
    task drive_sda_low;
        begin
            sda_drive = 0; // Drive SDA low
            #10; // Hold low for a while
            if (sda !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA should be driven low.");
            end
            sda_drive = 1; // Release SDA
        end
    endtask

    // Task to release SDA
    task release_sda;
        begin
            sda_drive = 1; // Release SDA (high-impedance)
            #10; // Wait for a while
            if (sda !== 1'bz) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA should be released (high-impedance).");
            end
        end
    endtask

    // Test sequence
    initial begin
        // Initialize control signal
        sda_drive = 1; // Start with SDA released
        #10;

        // Test driving SDA low
        drive_sda_low();

        // Test releasing SDA
        release_sda();

        // If all checks pass
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        $finish;
    end

endmodule
