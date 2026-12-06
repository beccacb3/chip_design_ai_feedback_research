module tb_REQ_GMA_ACK_STATE;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam CLK_PERIOD = 10; // Clock period for SCL

    // DUT signals
    reg scl;
    reg sda;
    wire sda_out;

    // Instantiate the DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda_out)
    );

    // Clock generation
    initial begin
        scl = 1'b1;
        forever #(CLK_PERIOD / 2) scl = ~scl; // Toggle SCL
    end

    // Task to drive SDA
    task drive_sda(input bit value);
        begin
            sda = value;
            #(CLK_PERIOD / 2); // Wait for half clock period
        end
    endtask

    // Task to perform I2C write operation
    task i2c_write(input [6:0] address, input [7:0] mem_address, input [7:0] data);
        begin
            // Start condition
            drive_sda(1'b0); // SDA low
            drive_sda(1'b1); // SDA high
            drive_sda(1'b0); // SDA low (start condition)

            // Send address with write bit
            for (int i = 6; i >= 0; i--) begin
                drive_sda(address[i]);
            end
            drive_sda(1'b0); // Write operation (R/W = 0)

            // Wait for acknowledgment from DUT
            #(CLK_PERIOD); // Wait for one clock cycle

            // Check acknowledgment for address
            if (sda_out !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged");
            end

            // Send memory address
            for (int i = 7; i >= 0; i--) begin
                drive_sda(mem_address[i]);
            end

            // Wait for acknowledgment from DUT
            #(CLK_PERIOD); // Wait for one clock cycle

            // Check acknowledgment for memory address
            if (sda_out !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address not acknowledged");
            end

            // Check if the state transitioned to data state after memory address acknowledgment
            // This assumes the DUT has a way to observe its internal state.
            // Here we would need to implement a way to check the state, which is not directly observable.
            // For the sake of this example, we will assume the DUT has a way to expose its state.
            // This is a placeholder for the actual state check.
            #(CLK_PERIOD); // Wait for state transition
            if (dut.state !== dut.data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] State did not transition to data after memory address acknowledgment");
            end

            // Send data
            for (int i = 7; i >= 0; i--) begin
                drive_sda(data[i]);
            end

            // Wait for acknowledgment from DUT
            #(CLK_PERIOD); // Wait for one clock cycle

            // Check acknowledgment for data
            if (sda_out !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data not acknowledged");
            end

            // Stop condition
            drive_sda(1'b0); // SDA low
            drive_sda(1'b1); // SDA high (stop condition)
        end
    endtask

    // Test sequence
    initial begin
        // Initialize SDA
        sda = 1'b1; // SDA is high when idle

        // Wait for some time before starting the test
        #(CLK_PERIOD * 10);

        // Perform I2C write operation
        i2c_write(I2C_ADR, 8'h00, 8'hAA); // Write data 0xAA to memory address 0x00

        // If all checks pass
        $display("PASS: [REQ_GMA_ACK_STATE]");
        $finish;
    end

endmodule
