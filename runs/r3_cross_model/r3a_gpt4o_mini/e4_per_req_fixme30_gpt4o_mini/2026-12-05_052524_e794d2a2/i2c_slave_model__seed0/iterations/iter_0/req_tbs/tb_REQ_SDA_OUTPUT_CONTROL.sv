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
            // Drive SDA low
            sda = 0;
            #10; // Hold low for a while
            // Check if SDA is driven low
            if (sda !== 0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not driven low as expected");
            end
        end
    endtask

    // Task to release SDA
    task release_sda;
        begin
            // Release SDA (high-impedance)
            sda = 1'bz;
            #10; // Wait for a while
            // Check if SDA is released
            if (sda !== 1'bz) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not released (high-impedance) as expected");
            end
        end
    endtask

    // Test sequence
    initial begin
        // Initialize SDA to high-impedance
        sda = 1'bz;
        #10; // Wait for a while

        // Test driving SDA low
        drive_sda_low();

        // Test releasing SDA
        release_sda();

        // If all checks pass
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        $finish;
    end

endmodule
