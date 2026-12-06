module tb_REQ_RESET_ON_START_STOP;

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

    // SDA control
    initial begin
        sda = 1'bz; // High impedance
    end

    // Task to generate start condition
    task start_condition();
        begin
            sda = 1; // Ensure SDA is high
            @(posedge scl); // Wait for SCL to go high
            sda = 0; // Start condition: SDA goes low while SCL is high
            @(posedge scl); // Wait for SCL to go high
        end
    endtask

    // Task to generate stop condition
    task stop_condition();
        begin
            @(posedge scl); // Wait for SCL to go high
            sda = 0; // Ensure SDA is low
            @(posedge scl); // Wait for SCL to go high
            sda = 1; // Stop condition: SDA goes high while SCL is high
        end
    endtask

    // Task to check the state of the DUT
    task check_state(logic [2:0] expected_state);
        begin
            // Check if the DUT is in the expected state
            if (dut.state !== expected_state) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] Expected state %b, got %b", expected_state, dut.state);
            end
        end
    endtask

    // Test sequence
    initial begin
        // Reset DUT to idle state
        @(posedge scl);
        check_state(dut.idle); // Check initial state

        // Test start condition reset
        start_condition();
        #1; // Small delay to allow DUT to process
        check_state(dut.idle); // Check if state is reset to idle after start

        // Test stop condition reset
        stop_condition();
        #1; // Small delay to allow DUT to process
        check_state(dut.idle); // Check if state is reset to idle after stop

        // If all checks pass
        $display("PASS: [REQ_RESET_ON_START_STOP]");
        $finish;
    end

endmodule
