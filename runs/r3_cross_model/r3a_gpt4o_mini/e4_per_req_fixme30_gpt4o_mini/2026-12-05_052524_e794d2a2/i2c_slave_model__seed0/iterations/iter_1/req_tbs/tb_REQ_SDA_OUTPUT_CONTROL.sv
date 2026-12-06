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
        sda = 1'bz;
        #10; // Wait for a while

        // Simulate a start condition and address acknowledgment
        // This should cause the DUT to drive SDA low
        // Assuming the DUT will drive SDA low after a start condition
        // (This part would typically involve sending a start condition)
        // For this test, we will directly check the behavior after the clock edge
        check_sda_driven_low();

        // Simulate releasing SDA (the DUT should release it)
        // This would typically happen after the data has been sent
        // For this test, we will directly check the behavior after the clock edge
        check_sda_released();

        // If all checks pass
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        $finish;
    end

endmodule
