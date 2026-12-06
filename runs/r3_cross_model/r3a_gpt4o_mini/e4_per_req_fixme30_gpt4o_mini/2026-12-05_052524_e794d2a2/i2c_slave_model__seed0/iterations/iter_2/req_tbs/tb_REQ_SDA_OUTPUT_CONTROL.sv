module tb_REQ_SDA_OUTPUT_CONTROL;

    // DUT signals
    logic scl;
    logic sda;
    logic sda_out; // Control signal for SDA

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

    // Continuous assignment to control SDA
    assign sda = (sda_out === 1'bz) ? 1'bz : sda_out;

    // Task to check if SDA is driven low
    task check_sda_driven_low;
        begin
            // Wait for a clock edge to sample SDA
            @(posedge scl);
            if (sda !== 0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not driven low as expected");
            end
        end
    endtask

    // Task to check if SDA is released (high-impedance)
    task check_sda_released;
        begin
            // Wait for a clock edge to sample SDA
            @(posedge scl);
            if (sda !== 1'bz) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not released (high-impedance) as expected");
            end
        end
    endtask

    // Test sequence
    initial begin
        // Initialize SDA to high-impedance
        sda_out = 1'bz;
        #10; // Wait for a while

        // Simulate a start condition
        // Drive SDA low to indicate start condition
        sda_out = 0; // Start condition
        #10; // Hold for a while
        sda_out = 1'bz; // Release SDA for address acknowledgment

        // Check if SDA is driven low after start condition
        check_sda_driven_low();

        // Simulate address acknowledgment
        // Assume DUT will drive SDA low after receiving its address
        // Wait for a clock edge to allow DUT to process
        @(posedge scl);
        sda_out = 0; // Acknowledge address
        #10; // Hold acknowledgment
        sda_out = 1'bz; // Release SDA

        // Check if SDA is released after acknowledgment
        check_sda_released();

        // If all checks pass
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        $finish;
    end

endmodule
