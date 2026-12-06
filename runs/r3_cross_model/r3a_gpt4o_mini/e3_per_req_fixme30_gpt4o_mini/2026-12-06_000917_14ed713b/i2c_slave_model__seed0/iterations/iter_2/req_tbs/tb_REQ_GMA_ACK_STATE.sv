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

    // SDA control
    assign sda = (sda_out) ? 1'bz : 1'b0; // Drive SDA low when DUT outputs data

    // Test procedure
    initial begin
        // Initialize SDA
        sda = 1'b1;

        // Wait for a stable state
        #(CLK_PERIOD);

        // Start condition: SDA goes low while SCL is high
        sda = 1'b0; 
        #(CLK_PERIOD);
        sda = 1'b1; // Release SDA
        #(CLK_PERIOD);

        // Send address (I2C_ADR) with R/W bit (0 for write)
        send_byte({I2C_ADR, 1'b0}); // Send address with write bit

        // Check for acknowledgment from DUT
        check_ack();

        // Send memory address (e.g., 0x01)
        send_byte(8'h01); // Send memory address

        // Check for acknowledgment from DUT
        check_ack();

        // Wait for a brief moment to allow state transition
        #(CLK_PERIOD * 2); // Ensure DUT has time to process

        // Check if the DUT transitions to data state
        check_state(dut.state, dut.data);

        // End simulation
        $display("PASS: [REQ_GMA_ACK_STATE]");
        $finish;
    end

    // Task to send a byte
    task send_byte(input logic [7:0] byte);
        integer i;
        for (i = 7; i >= 0; i--) begin
            sda = byte[i]; // Drive SDA with the bit
            #(CLK_PERIOD); // Wait for SCL high
            #(CLK_PERIOD); // Wait for SCL low
        end
    endtask

    // Task to check acknowledgment
    task check_ack();
        // Wait for SCL to go high
        #(CLK_PERIOD);
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Acknowledgment not received");
        end
        // Wait for SCL to go low
        #(CLK_PERIOD);
    endtask

    // Task to check the current state of the DUT
    task check_state(input logic [2:0] current_state, input logic expected_state);
        if (current_state !== expected_state) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Expected state %0b, got %0b", expected_state, current_state);
        end
    endtask

endmodule
