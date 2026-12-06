module tb_REQ_RESET_ON_START_STOP;

    // DUT signals
    logic scl;
    logic sda;
    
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
            @(posedge scl); // Ensure SCL is high
            sda = 1; // SDA goes high
        end
    endtask

    // Task to generate stop condition
    task stop_condition();
        begin
            @(posedge scl); // Wait for SCL to go high
            sda = 0; // SDA goes low
            @(posedge scl); // Wait for SCL to go high
            sda = 1; // SDA goes high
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
        // Wait for some time before starting the test
        #10;

        // Test start condition reset
        start_condition();
        check_state(dut.idle); // Check if FSM is reset to idle after start
        #10; // Wait for a bit

        // Test stop condition reset
        stop_condition();
        check_state(dut.idle); // Check if FSM is reset to idle after stop

        // If all checks pass
        $display("PASS: [REQ_RESET_ON_START_STOP]");
        $finish;
    end

endmodule
