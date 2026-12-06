module tb_REQ_RESET_ON_START_STOP;

    // DUT signals
    logic scl;
    tri sda; // SDA as inout

    // DUT instance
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
            sda = 0; // SDA goes low
            @(posedge scl); // Wait for SCL to go high
            @(posedge scl); // Wait for SCL to go high again
            sda = 1'bz; // Release SDA
        end
    endtask

    // Task to generate stop condition
    task stop_condition();
        begin
            @(posedge scl); // Wait for SCL to go high
            sda = 1; // SDA goes high
            @(posedge scl); // Wait for SCL to go high again
            sda = 1'bz; // Release SDA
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

    // Test procedure
    initial begin
        // Reset DUT to idle state
        @(posedge scl); // Wait for SCL to stabilize
        check_state(dut.idle); // Check initial state

        // Test start condition reset
        start_condition();
        #10; // Allow time for DUT to process
        check_state(dut.idle); // Check if state is idle after start condition

        // Test stop condition reset
        stop_condition();
        #10; // Allow time for DUT to process
        check_state(dut.idle); // Check if state is idle after stop condition

        // If all checks pass
        $display("PASS: [REQ_RESET_ON_START_STOP]");
        $finish;
    end

endmodule
