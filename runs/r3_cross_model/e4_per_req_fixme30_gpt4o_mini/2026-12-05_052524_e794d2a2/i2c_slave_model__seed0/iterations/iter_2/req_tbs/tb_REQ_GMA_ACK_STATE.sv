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
        forever #(CLK_PERIOD / 2) scl = ~scl;
    end

    // Task to drive SDA line
    task drive_sda(input bit value);
        begin
            sda = value;
            #(CLK_PERIOD / 2); // Hold value for half clock period
        end
    endtask

    // Task to perform I2C start condition
    task i2c_start();
        begin
            drive_sda(1); // SDA high
            #(CLK_PERIOD); // Wait for clock
            drive_sda(0); // SDA low
            #(CLK_PERIOD); // Wait for clock
        end
    endtask

    // Task to perform I2C stop condition
    task i2c_stop();
        begin
            drive_sda(0); // SDA low
            #(CLK_PERIOD); // Wait for clock
            drive_sda(1); // SDA high
            #(CLK_PERIOD); // Wait for clock
        end
    endtask

    // Task to send address and memory address
    task send_address(input bit [6:0] address, input bit rw);
        integer i;
        begin
            for (i = 6; i >= 0; i--) begin
                drive_sda(address[i]); // Send address bits
            end
            drive_sda(rw); // Send R/W bit
            #(CLK_PERIOD); // Wait for clock
        end
    endtask

    // Task to send memory address
    task send_memory_address(input bit [7:0] mem_addr);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                drive_sda(mem_addr[i]); // Send memory address bits
            end
            #(CLK_PERIOD); // Wait for clock
        end
    endtask

    // Test procedure
    initial begin
        // Initialize SDA
        sda = 1'b1;

        // Start I2C communication
        i2c_start();

        // Send address with write operation
        send_address(I2C_ADR, 1'b0); // 0 for write

        // Check for acknowledgment (sda should be driven low by DUT)
        #(CLK_PERIOD); // Allow time for DUT to process
        if (sda_out !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Acknowledgment not received after address.");
        end

        // Send memory address
        send_memory_address(8'hAA); // Example memory address

        // Check for acknowledgment (sda should be driven low by DUT)
        #(CLK_PERIOD); // Allow time for DUT to process
        if (sda_out !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Acknowledgment not received after memory address.");
        end

        // Check if the DUT transitions to data state
        #(CLK_PERIOD * 2); // Allow time for state transition
        if (dut.state !== dut.data) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] DUT did not transition to data state after memory address acknowledgment.");
        end

        // Stop I2C communication
        i2c_stop();

        // All tests passed
        $display("PASS: [REQ_GMA_ACK_STATE]");
        $finish;
    end

endmodule
