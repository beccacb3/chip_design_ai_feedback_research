module tb_REQ_START_STOP_DETECTION;

    // DUT signals
    logic scl;
    tri sda; // Inout signal for SDA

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

    // Task to drive SDA
    task drive_sda(input logic value);
        begin
            // Drive SDA low or high
            if (value === 1'b0) begin
                sda = 1'b0; // Drive SDA low
            end else begin
                sda = 1'bz; // Release SDA (high impedance)
            end
            #1; // Wait for a short time to allow DUT to sample
        end
    endtask

    // Task to check start condition
    task check_start_condition();
        if (dut.sta !== 1'b1 || dut.sto !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Start condition not detected correctly.");
        end
        if (dut.i2c_reset !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] i2c_reset not asserted on start condition.");
        end
    endtask

    // Task to check stop condition
    task check_stop_condition();
        if (dut.sto !== 1'b1 || dut.sta !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Stop condition not detected correctly.");
        end
        if (dut.i2c_reset !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] i2c_reset not asserted on stop condition.");
        end
    endtask

    // Test sequence
    initial begin
        // Initialize SDA
        sda = 1'b1; // Release SDA initially

        // Test Start Condition
        @(posedge scl); // Wait for SCL to go high
        drive_sda(1'b0); // SDA goes low
        @(posedge scl); // Wait for SCL to go high again
        check_start_condition(); // Check if start condition is detected

        // Test Stop Condition
        @(posedge scl); // Wait for SCL to go high
        drive_sda(1'b1); // SDA goes high
        @(posedge scl); // Wait for SCL to go high again
        check_stop_condition(); // Check if stop condition is detected

        // Test low clock with SDA low
        drive_sda(1'b0); // Drive SDA low
        @(posedge scl); // Wait for SCL to go high
        if (dut.sta !== 1'b0 || dut.sto !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Low clock with SDA low failed.");
        end

        // Test low clock with SDA high
        drive_sda(1'b1); // Drive SDA high
        @(posedge scl); // Wait for SCL to go high
        if (dut.sta !== 1'b0 || dut.sto !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Low clock with SDA high failed.");
        end

        // End of tests
        $display("PASS: [REQ_START_STOP_DETECTION]");
        $finish;
    end

endmodule
