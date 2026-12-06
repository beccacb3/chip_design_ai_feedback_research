module tb_i2c_slave_model;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 16;

    // DUT Signals
    reg scl;
    reg sda;
    wire sda_out;

    // DUT Instance
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda_out)
    );

    // Internal Signals
    reg [7:0] mem [0:MEM_SIZE-1];
    reg [7:0] expected_data;
    reg [3:0] mem_addr;
    reg [2:0] state;
    reg [2:0] bit_cnt;
    reg rw; // Read/Write flag

    // Clock Generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA Control
    assign sda = (sda_out) ? 1'bz : 1'b0; // Drive low when sda_out is 0

    // Test Procedure
    initial begin
        // Initialize memory
        for (int i = 0; i < MEM_SIZE; i++) begin
            mem[i] = 8'hFF; // Initialize memory with 0xFF
        end

        // Initialize SDA
        sda = 1'b1; // Release SDA

        // Start Test
        test_start_stop_detection();
        test_address_recognition();
        test_memory_address_reception();
        test_write_data_storage();
        test_read_data_shift_out();
        test_data_ack_state();
        test_sda_output_control();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task Definitions
    task test_start_stop_detection();
        // Start Condition
        sda = 1; #1; // SDA high
        scl = 1; #1; // SCL high
        sda = 0; #1; // SDA low (Start)
        @(posedge scl); // Wait for clock
        assert(dut.i2c_reset == 1) else $fatal(1, "[REQ_START_STOP_DETECTION] Start condition not detected");

        // Stop Condition
        sda = 0; #1; // SDA low
        scl = 1; #1; // SCL high
        sda = 1; #1; // SDA high (Stop)
        @(posedge scl); // Wait for clock
        assert(dut.i2c_reset == 1) else $fatal(1, "[REQ_START_STOP_DETECTION] Stop condition not detected");
    endtask

    task test_address_recognition();
        // Send Address
        send_byte({I2C_ADR, 1'b0}); // Write operation
        @(posedge scl); // Wait for clock
        assert(dut.my_adr == 1) else $fatal(1, "[REQ_ADDRESS_RECOGNITION] Address match failed");

        // Mismatch
        send_byte({7'b000_0001, 1'b0}); // Wrong address
        @(posedge scl); // Wait for clock
        assert(dut.my_adr == 0) else $fatal(1, "[REQ_ADDRESS_RECOGNITION] Address mismatch failed");
    endtask

    task test_memory_address_reception();
        // Write Memory Address
        send_byte(8'h0A); // Valid address
        @(posedge scl); // Wait for clock
        assert(dut.mem_adr == 8'h0A) else $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] Memory address not received correctly");

        // Out of Range Address
        send_byte(8'hFF); // Invalid address
        @(posedge scl); // Wait for clock
        assert(dut.mem_adr != 8'hFF) else $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] Address out of range acknowledged");
    endtask

    task test_write_data_storage();
        // Write Data
        send_byte(8'h55); // Data to write
        @(posedge scl); // Wait for clock
        assert(mem[dut.mem_adr] == 8'h55) else $fatal(1, "[REQ_WRITE_DATA_STORAGE] Data not stored correctly");
    endtask

    task test_read_data_shift_out();
        // Preload Data
        mem[0] = 8'hAA; // Preload data
        send_byte({I2C_ADR, 1'b1}); // Read operation
        @(posedge scl); // Wait for clock
        assert(dut.mem_do == 8'hAA) else $fatal(1, "[REQ_READ_DATA_PRELOAD] Data not preloaded correctly");
    endtask

    task test_data_ack_state();
        // Acknowledge after read
        send_byte(8'h00); // Dummy byte to trigger ack
        @(posedge scl); // Wait for clock
        assert(dut.acc_done == 1) else $fatal(1, "[REQ_DATA_ACK_STATE] Acknowledgment not handled correctly");
    endtask

    task test_sda_output_control();
        // Check SDA output control
        sda = 0; #1; // Drive low
        @(posedge scl); // Wait for clock
        assert(dut.sda_o == 0) else $fatal(1, "[REQ_SDA_OUTPUT_CONTROL] SDA not driven low correctly");
        sda = 1; #1; // Release
        @(posedge scl); // Wait for clock
        assert(dut.sda_o == 1) else $fatal(1, "[REQ_SDA_OUTPUT_CONTROL] SDA not released correctly");
    endtask

    // Helper Task to Send Byte
    task send_byte(input [7:0] byte);
        for (int i = 7; i >= 0; i--) begin
            sda = byte[i]; #1; // Send bit
            @(posedge scl); // Wait for clock
        end
        sda = 1; // Release SDA
        @(posedge scl); // Wait for clock
    endtask

endmodule
